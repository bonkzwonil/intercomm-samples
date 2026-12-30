#!/usr/bin/env python3
# Copyright (c) 2026 Mathias Menzel-Nielsen, BSD 2-Clause License
"""Demo market for the stock exchange (EXCH).

Two traders use two 3270 terminals and press the same keys as a person:

  the market maker  offers to buy a little below and to sell a little above
                    a price that wanders up and down
  the taker         buys or sells at random, so that trades happen

Both also trade with you. Intercomm must be running. Stop with Ctrl-C; the
open orders are then cancelled.

Needs Python 3 and the program s3270 (package x3270 or s3270).
"""
import argparse
import random
import shutil
import subprocess
import sys
import threading
import time

START_PRICE = {'AAPL': 250.00, 'AMZN': 220.00, 'MSFT': 480.00, 'NVDA': 180.00}  # invented

# Positions on the screen, counted from 0
INPUT_ROW = 18
INPUT_COLUMN = {'side': 11, 'symbol': 21, 'quantity': 40, 'limit': 53}
ANSWER_ROW = 20
BOARD_ROWS = range(2, 10)


class Terminal:
    """A 3270 terminal: s3270 reads commands from a pipe and answers them."""

    def __init__(self, host):
        # A session of its own: Ctrl-C must stop this program, not s3270
        self.process = subprocess.Popen(
            ['s3270', '-model', '3279-2'], stdin=subprocess.PIPE,
            stdout=subprocess.PIPE, text=True, start_new_session=True)
        self.command('Toggle(AidWait,off)')
        self.command(f'Connect({host})')
        try:
            self.command('Wait(3,InputField)')
        except RuntimeError:
            self.press('Clear')     # only the Hercules logo: CLEAR brings the logon screen

    def command(self, text):
        self.process.stdin.write(text + '\n')
        self.process.stdin.flush()
        data = []
        for line in self.process.stdout:
            line = line.rstrip('\n')
            if line == 'ok':
                return data
            if line == 'error':
                break
            if line.startswith('data: '):
                data.append(line[6:])
        raise RuntimeError(f'{text}: {" ".join(data)}')

    def screen(self):
        return self.command('Ascii()')

    def type(self, text):
        self.command(f'String("{text}")')

    def press(self, key):
        """Press a key and wait until the keyboard is unlocked again."""
        self.command(key)
        try:
            self.command('Wait(4,Unlock)')
        except RuntimeError:
            self.command('Reset')

    def close(self):
        self.command('Disconnect')
        self.process.stdin.close()
        self.process.wait(5)


class Pace:
    """Keeps both traders together to a number of actions per second."""

    def __init__(self, rate):
        self.interval = 1 / rate if rate else 0
        self.next = 0
        self.lock = threading.Lock()

    def wait(self):
        with self.lock:
            self.next = max(self.next + self.interval, time.time())
            delay = self.next - time.time()
        stop.wait(max(0, delay))


class Trader:
    def __init__(self, host, pace):
        self.pace = pace
        self.orders = 0
        self.terminal = Terminal(host)
        self.start_exchange()

    def start_exchange(self):
        t = self.terminal
        for _ in range(5):
            if any('Logon ===>' in line for line in t.screen()):
                t.type('LOGON APPLID=INTERCOM ')
                t.press('Enter')
            try:
                t.press('Clear')
                t.type('EXCH,')
                t.press('Enter')
            except RuntimeError:        # keyboard was locked
                t.command('Reset')
            for _ in range(30):
                if 'STOCK EXCHANGE' in t.screen()[0]:
                    return
                time.sleep(0.1)
        raise RuntimeError('no exchange screen, is Intercomm running?')

    def send(self, key, **fields):
        """Fill in input fields, press a key, return the answer line."""
        t = self.terminal
        for name, value in fields.items():
            t.command(f'MoveCursor({INPUT_ROW},{INPUT_COLUMN[name]})')
            t.command('EraseEOF')
            t.type(value)
        t.press(key)
        screen = t.screen()
        if 'STOCK EXCHANGE' not in screen[0]:
            self.start_exchange()
            return ''
        return screen[ANSWER_ROW].strip()

    def order(self, side, symbol, quantity, price):
        """ENTER checks the order, PF5 sends it."""
        self.pace.wait()
        answer = self.send('Enter', side=side, symbol=symbol,
                           quantity=str(quantity), limit=f'{price:.2f}')
        if 'PRESS PF5' in answer and 'SENT' in self.send('PF(5)'):
            self.orders += 1

    def cancel(self, symbol):
        self.pace.wait()
        self.send('PF(6)', symbol=symbol)

    def watch(self, symbol):
        if symbol not in self.board():
            answer = self.send('PF(4)', symbol=symbol)
            if 'WATCHED' not in answer:
                raise RuntimeError(f'{symbol}: {answer}')

    def board(self):
        """{symbol: last price or None}"""
        rows = [self.terminal.screen()[r] for r in BOARD_ROWS]
        last = {row[1:9].strip(): row[11:19].strip(' -') for row in rows if row.strip()}
        return {symbol: float(price) if price else None for symbol, price in last.items()}

    def leave(self, symbols):
        for symbol in symbols:
            self.cancel(symbol)
        self.terminal.press('PF(3)')
        self.terminal.press('Clear')
        self.terminal.close()


def make_market(trader, price, home):
    """Move each price a little, replace the old offers by new ones."""
    while not stop.is_set():
        for symbol in price:
            step = random.gauss(0, price[symbol] * 0.0008)
            back = (home[symbol] - price[symbol]) * 0.01       # do not drift away
            price[symbol] = max(price[symbol] + step + back, 1)
            spread = max(price[symbol] * 0.0004, 0.01)
            trader.cancel(symbol)
            for level in (1, 2):
                for side, sign in (('B', -1), ('S', 1)):
                    if stop.is_set():
                        return
                    trader.order(side, symbol, random.randint(1, 9) * 100 * level,
                                 price[symbol] + sign * spread * level)


def take(trader, price):
    """Buy or sell at a price that meets the offers, cancel the rest."""
    while not stop.is_set():
        symbol = random.choice(list(price))
        side, sign = random.choice((('B', 1), ('S', -1)))
        trader.order(side, symbol, random.randint(1, 12) * 50,
                     price[symbol] + sign * max(price[symbol] * 0.001, 0.02))
        trader.cancel(symbol)


def run(work, *arguments):
    """Body of a thread: an error in one trader stops both."""
    try:
        work(*arguments)
    except Exception as error:
        errors.append(str(error))
        stop.set()


parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument('--host', default='localhost:3270', help='TK5, default localhost:3270')
parser.add_argument('--symbols', default=','.join(START_PRICE), help='up to 8, default %(default)s')
parser.add_argument('--rate', type=float, default=2,
                    help='orders and cancels per second, default 2; 0 = full speed')
options = parser.parse_args()
symbols = options.symbols.upper().split(',')
if len(symbols) > 8:
    sys.exit('at most 8 symbols fit on the board')
if not shutil.which('s3270'):
    sys.exit('s3270 not found, please install x3270 or s3270')

stop = threading.Event()
errors = []
try:
    pace = Pace(options.rate)
    maker, taker = Trader(options.host, pace), Trader(options.host, pace)
    for symbol in symbols:
        maker.watch(symbol)
    time.sleep(1)                       # the board is updated a moment later
except RuntimeError as error:
    sys.exit(str(error))

last = maker.board()
price = {s: last.get(s) or START_PRICE.get(s, 100.00) for s in symbols}
threads = [threading.Thread(target=run, args=(make_market, maker, price, dict(price))),
           threading.Thread(target=run, args=(take, taker, price))]
for thread in threads:
    thread.start()
try:
    while not stop.wait(5):
        print(f'{maker.orders + taker.orders:6} orders  ',
              '  '.join(f'{s} {p:.2f}' for s, p in price.items()), flush=True)
except KeyboardInterrupt:
    print('cancelling the open orders ...')
stop.set()
for thread in threads:
    thread.join()
if errors:
    sys.exit('\n'.join(errors))
for trader in (maker, taker):
    trader.leave(symbols)
