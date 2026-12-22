<div align="center">

<img src="logo.png" alt="hamster-bot" width="360">

# hamster-bot

**Self-hosted crypto trading bot · algorithmic trading · portfolio backtesting**

On the market since 2018. Free. Runs on your own computer or server.

**English** · [Русский](README.md)

[![Website](https://img.shields.io/badge/website-hamster--bot.com-f5a000?style=for-the-badge)](https://hamster-bot.com/en?utm_source=github&utm_medium=readme)
[![Telegram](https://img.shields.io/badge/Telegram-EN%20chat-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/hamster_EN)
[![YouTube](https://img.shields.io/badge/YouTube-@hamster--bot-FF0000?style=for-the-badge&logo=youtube&logoColor=white)](https://www.youtube.com/@hamster-bot)

![Windows](https://img.shields.io/badge/Windows-x64-0078D6?logo=windows&logoColor=white)
![Linux](https://img.shields.io/badge/Linux-x64%20%7C%20arm64-FCC624?logo=linux&logoColor=black)
![macOS](https://img.shields.io/badge/macOS-x64%20%7C%20arm64-000000?logo=apple&logoColor=white)
![Self-hosted](https://img.shields.io/badge/self--hosted-✔-success)
![API + MCP](https://img.shields.io/badge/HTTP%20API%20%2B%20MCP-✔-blueviolet)

[About](#about) · [Ways to run it](#two-ways-to-run-it) · [Exchanges](#supported-exchanges) · [Download](#download-and-install) · [Screenshots](#screenshots) · [Features](#features) · [Backtester](#backtester) · [API and MCP](#api-and-mcp) · [Videos](#videos) · [Contacts](#contacts)

</div>

---

## About

**hamster-bot** automates strategy trading on crypto exchanges and lets you build your own trading system out of many algorithms.

- **Self-hosted.** The bot runs on your server or PC. Your API keys and data stay on your machine.
- **Cross-platform.** Native builds for Windows, Linux and macOS: a single executable with no dependencies.
- **20+ strategies.** Trend, counter-trend, breakout, mean reversion and TradingView signals.
- **Built-in tick-level portfolio backtester** with a parameter optimizer, heatmaps and 3D surfaces.
- **Web interface, HTTP API and MCP server.** Control the bot from a browser, scripts or an AI assistant (Claude and other MCP clients).
- **Free.** The hosted version is optional.

hamster-bot is free but not open source: this repository holds the builds, install scripts and documentation.

---

## Two ways to run it

| | Self-hosted | Online version |
|---|---|---|
| Where it runs | Your computer or VPS | Our server, 24/7 |
| Setup and updates | You | Us |
| API keys | On your machine | In your personal bot on our server |
| Trading features | Same | Same |
| Price | Free | 14 days free, then from 19 USDT a month |
| Start | [Download](#download-and-install) | [Learn more](https://hamster-bot.com/en/online?utm_source=github&utm_medium=readme) or message [@dreamcast2](https://t.me/dreamcast2) |

New to algo trading? Read the [beginner guide](https://hamster-bot.com/en/start?utm_source=github&utm_medium=readme). You can start on an exchange demo account.

---

## Supported exchanges

<table>
  <tr>
    <td align="center" width="25%"><img src="docs/img/exchanges/bybit.png" height="32" alt="Bybit"><br><a href="https://hamster-bot.com/en/exchange/bybit"><b>Bybit</b></a></td>
    <td align="center" width="25%"><img src="docs/img/exchanges/binance.png" height="32" alt="Binance"><br><a href="https://hamster-bot.com/en/exchange/binance"><b>Binance</b></a><br><sub><a href="https://t.me/bothamster/287">API broker</a></sub></td>
    <td align="center" width="25%"><img src="docs/img/exchanges/okex.png" height="32" alt="OKX"><br><a href="https://hamster-bot.com/en/exchange/okx"><b>OKX</b></a></td>
    <td align="center" width="25%"><img src="docs/img/exchanges/mexc.png" height="32" alt="MEXC"><br><a href="https://hamster-bot.com/en/exchange/mexc"><b>MEXC</b></a></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/img/exchanges/bingx.png" height="32" alt="BingX"><br><a href="https://hamster-bot.com/en/exchange/bingx"><b>BingX</b></a></td>
    <td align="center"><a href="https://hamster-bot.com/en/exchange/bitunix"><b>Bitunix</b></a></td>
    <td align="center"><img src="docs/img/exchanges/huobi.png" height="32" alt="HTX"><br><a href="https://hamster-bot.com/en/exchange/htx"><b>HTX</b></a></td>
    <td align="center"><img src="docs/img/exchanges/kucoin.png" height="32" alt="KuCoin"><br><a href="https://hamster-bot.com/en/exchange/kucoin"><b>KuCoin</b></a></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/img/exchanges/gate.png" height="32" alt="Gate.io"><br><a href="https://hamster-bot.com/en/exchange/gate"><b>Gate.io</b></a></td>
    <td align="center"><img src="docs/img/exchanges/bitget.png" height="32" alt="Bitget"><br><a href="https://hamster-bot.com/en/exchange/bitget"><b>Bitget</b></a></td>
    <td align="center"><img src="docs/img/exchanges/phemex.png" height="32" alt="Phemex"><br><a href="https://hamster-bot.com/en/exchange/phemex"><b>Phemex</b></a></td>
    <td align="center"><img src="docs/img/exchanges/weex.png" height="32" alt="WEEX"><br><a href="https://hamster-bot.com/en/exchange/weex"><b>WEEX</b></a></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/img/exchanges/backpack.png" height="32" alt="Backpack"><br><a href="https://hamster-bot.com/en/exchange/backpack"><b>Backpack</b></a></td>
    <td align="center"><img src="docs/img/exchanges/btse.png" height="32" alt="BTSE"><br><a href="https://hamster-bot.com/en/exchange/btse"><b>BTSE</b></a></td>
    <td align="center"><img src="docs/img/exchanges/hyperliquid.png" height="32" alt="Hyperliquid"><br><a href="https://hamster-bot.com/en/exchange/hyperliquid"><b>Hyperliquid</b></a></td>
    <td align="center"><img src="docs/img/exchanges/tiger.png" height="32" alt="Tiger"><br><b>Tiger</b><br><sub>broker for Bybit, Binance</sub></td>
  </tr>
</table>

Also supported: [LBank](https://hamster-bot.com/en/exchange/lbank), [Bitfinex](https://hamster-bot.com/en/exchange/bitfinex), [Aster](https://hamster-bot.com/en/exchange/aster), [Pionex](https://hamster-bot.com/en/exchange/pionex), [WhiteBIT](https://hamster-bot.com/en/exchange/whitebit), [Toobit](https://hamster-bot.com/en/exchange/toobit), [Coinbase](https://hamster-bot.com/en/exchange/coinbase).

Details and API key setup are at [hamster-bot.com/en/exchange](https://hamster-bot.com/en/exchange). If you open an exchange account, using the referral links on the website supports the project.

**Partnerships that are now history.** hamster-bot has been running since 2018 and has outlived two exchanges it was an official partner of: **FTX** ([trading integration](https://web.archive.org/web/20221126170138/https://help.ftx.com/hc/ru/articles/360037912451-%D0%A2%D0%BE%D1%80%D0%B3%D0%BE%D0%B2%D1%8B%D0%B5-%D0%B8%D0%BD%D1%82%D0%B5%D0%B3%D1%80%D0%B0%D1%86%D0%B8%D0%B8-FTX), closed in November 2022) and **BitMEX** ([joint trading campaign](https://web.archive.org/web/20250121174420/https://www.bitmex.com/partners/hamsterbot-trading-campaign), [blog post](https://web.archive.org/web/20231208225023/https://blog.bitmex.com/bitmex-x-hamster-bot-automated-trading-with-just-a-few-clicks/), closed on 23 September 2026).

---

## Download and install

| Platform | Archive |
|---|---|
| 🪟 **Windows** x64 | [hb.zip](https://github.com/ksandric/hamster-bot/blob/master/hb.zip?raw=true) |
| 🐧 **Linux** x64 | [hb_linux-x64.zip](https://github.com/ksandric/hamster-bot/blob/master/hb_linux-x64.zip?raw=true) |
| 🐧 **Linux** arm64 | [hb_linux-arm64.zip](https://github.com/ksandric/hamster-bot/blob/master/hb_linux-arm64.zip?raw=true) |
| 🍎 **macOS** x64 (Intel) | [hb_osx-x64.zip](https://github.com/ksandric/hamster-bot/blob/master/hb_osx-x64.zip?raw=true) |
| 🍎 **macOS** arm64 (Apple Silicon) | [hb_osx-arm64.zip](https://github.com/ksandric/hamster-bot/blob/master/hb_osx-arm64.zip?raw=true) |

Once started, the web interface opens in a browser at `http://127.0.0.1:<port>` (port `80` by default on a local machine). Then add your exchange API key and set up a strategy. Give the key **trading permission only, never withdrawals**.

<details>
<summary><b>🐧 Linux (VPS): one-command install</b></summary>

> Recommended OS: Ubuntu 20.04 / 22.04 / 24.04. Pick a server location **outside the US**: exchanges block requests from there (Europe and Asia are fine). The cheapest plan is enough for a first VPS.

1. Create a folder for the bot (you can install several bots in different folders: `hb1`, `hb2` …):
   ```bash
   mkdir -p /opt/hb1
   ```
2. Go to it:
   ```bash
   cd /opt/hb1
   ```
3. Download and run the install script (it downloads and unpacks the archive and creates a systemd `.service`):
   ```bash
   wget -qO- https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/install_local.sh | bash
   ```
4. The script asks for a port and checks that it is free. We suggest numbering ports in order, starting from `81`.

The bot runs as a service: it starts with the server and restarts after a crash.

```bash
journalctl --follow -u hamster-bot_1.service   # live log
systemctl status hamster-bot_1.service         # status
systemctl restart hamster-bot_1.service        # restart
systemctl stop hamster-bot_1.service           # stop
```

**Update** the bot in the current folder (positions and orders are not closed):

```bash
cd /opt/hb1
wget -qO- https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/update_local.sh | bash
```

**Update or restart all active bots on the server:**

```bash
wget -qO- https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/update_all.sh | bash
wget -qO- https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/restart_all.sh | bash
```

Full instructions: [hamster-bot.com/en/bot](https://hamster-bot.com/en/bot).

</details>

<details>
<summary><b>🪟 Windows</b></summary>

Create a separate folder for each bot (for example `C:\bots\bot_1`). There are two ways to install:

- **Manually:** download [hb.zip](https://github.com/ksandric/hamster-bot/blob/master/hb.zip?raw=true), unpack it into the bot folder and run `hb_c.exe`.
- **With the [manage_local.bat](https://raw.githubusercontent.com/ksandric/hamster-bot/refs/heads/master/manage_local.bat) script:** put it in an empty bot folder and double-click it. It asks for administrator rights and shows a menu: install, install as a service (autostart via Task Scheduler, firewall port, auto-restart), update, stop/start, view the log.

You can also update the bot with a button in the web interface.

</details>

<details>
<summary><b>🍎 macOS</b></summary>

Download [hb_osx-x64.zip](https://github.com/ksandric/hamster-bot/blob/master/hb_osx-x64.zip?raw=true) (or [hb_osx-arm64.zip](https://github.com/ksandric/hamster-bot/blob/master/hb_osx-arm64.zip?raw=true) for Apple Silicon), unpack it into an `hb` folder on the desktop and run in the terminal:

```bash
cd Desktop/hb
chmod a+x hb_c
xattr -dr com.apple.quarantine .   # remove the quarantine flag
codesign --force --sign - ./hb_c   # sign locally
./hb_c
```

</details>

<details>
<summary><b>🔔 WatchDog: an alert when the bot goes offline</b></summary>

An independent external service checks that the bot is alive. If the bot stops responding, you get a `WARNING! Bot is offline.` message in Telegram. Set it up in `settings_program.json`: `"watchdog": true/false` and `"watchdog_timer_minutes"` (60 is recommended).

</details>

---

## Screenshots

<table>
  <tr>
    <td width="50%"><img src="docs/img/screenshot_1.png" alt="Bots tab"><br><sub><b>Bots tab</b></sub></td>
    <td width="50%"><img src="docs/img/screenshot_2.png" alt="Strategy settings"><br><sub><b>Strategy settings</b></sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/img/screenshot_3.png" alt="Chart view"><br><sub><b>Chart view</b></sub></td>
    <td width="50%"><img src="docs/img/screenshot_4.png" alt="Log"><br><sub><b>Log</b></sub></td>
  </tr>
</table>

---

## Features

### Controlling the bot

- **Web interface.** Monitor and control the bot from any browser. Positions, balance and settings update in real time.
- **Console interface** with a dashboard mode: a compact status table of all active bots.
- **Telegram notifications.** Trade entries and exits as chart images, plus alerts on critical events. Each strategy can have its own chat.
- **TradingView alerts** via Webhook URL: positions open and close automatically on your signals.
- **Updates without stopping trading.** One button in the interface; open positions and orders are not closed.
- **Plain `.json` configs** if you prefer to edit files.

### Performance

Built to run many accounts and setups in one bot. Tested for stability with **2000+ bots in one process**. A bot with five strategies on three accounts uses about **70 MB of memory**.

### Money and risk management

- Position size: fixed (in coins or USDT) or a percentage of the balance.
- Exits: Take Profit, Stop Loss, Trailing Stop, indicator signals, time, account margin, breakeven, a pause after a loss or a profit.
- Take Profit by margin balance (equity).
- Automatic transfer of profit from the trading account to the funding account.

### Trading strategies

Combine strategies into your own portfolio. Optional auto-rebalancing lets strategies share profit and loss with each other.

| Type | Strategies |
|---|---|
| **Trend / breakout** | [ZigZag (ZZ, ZZ-2, ZZ-6)](https://hamster-bot.com/en/algo/zigzag), [ZigZag Double](https://hamster-bot.com/en/algo/zigzag-double), [Donchian Channel](https://hamster-bot.com/en/algo/donchianchannel), Channel Close Strategy, [RiskTurtle](https://hamster-bot.com/en/algo/riskturtle), [Moving Average Crossover](https://hamster-bot.com/en/algo/movingaveragecrossover), [Squeeze](https://hamster-bot.com/en/algo/squeeze), [RSI Pullback](https://hamster-bot.com/en/algo/rsipullback), [DoubleDragon](https://hamster-bot.com/en/algo/doubledragon) |
| **Counter-trend / mean reversion** | [MRS](https://hamster-bot.com/en/algo/mrs), [MRS2](https://hamster-bot.com/en/algo/mrs2), [MRS3](https://hamster-bot.com/en/algo/mrs3), [HiDeep](https://hamster-bot.com/en/algo/hideep), [RedFlag](https://hamster-bot.com/en/algo/redflag), SmartProfit, ShadowOverlap, TV MAPM, MZ |
| **TradingView signals** | [TradingView Alerts / Webhook](https://hamster-bot.com/en/algo) |
| **Other** | Volume Market, [Close Position Delete Orders](https://hamster-bot.com/en/algo/closepositiondeleteorders) |

📖 [All strategies →](https://hamster-bot.com/en/algo)

**Need your own strategy?** Any idea or Pine Script strategy can be added to hamster-bot: use the [form](https://forms.gle/RLVqNCjg4dtosqmF6) or message the [developer](https://t.me/dreamcast2). It becomes a full implementation that manages orders and the position in real time, not alert-based trading.

---

## Backtester

> The backtester is built into the bot, so there is nothing else to install. It sends no orders and needs no API keys.

- **Portfolio test.** Different strategies on different pairs and timeframes share one balance: total deposit load, combined drawdown, overlapping positions.
- **The same production code.** The backtest runs the code the bot trades with, not a rewrite of the logic.
- **Simulation inside the candle.** The strategy is called on every change of the forming candle, so trailing stops, order moves and exits inside a candle are modelled.
- **Realistic costs.** Maker and taker fees, slippage and delay of market and stop orders, funding, limit fills capped by candle volume.
- **Automatic data download.** Bybit, Binance, OKX, Gate and the bot's other crypto exchanges (history depth depends on the exchange), or your own CSV data.
- **Interactive HTML report.** Equity curve, monthly heatmap, trade charts for each pair and 50+ metrics: Sharpe, Sortino, Calmar, CAGR, Recovery Factor and more.
- **Overfitting checks.** Monte Carlo on trades, PnL without the best trades and the best pair, top 5 drawdowns, MAE/MFE, results by market regime.
- **Parameter optimizer.** Search any settings on all CPU cores, with Monte Carlo sampling for huge spaces. Results come as a table, heatmaps and 3D surfaces.
- **Robustness checks.** Walk-forward, a parameter plateau map, a one-click stress test, run comparison.

**Quick start:**

1. Put strategy `.json` settings into `tester/settings_strategy`, or create them in the tester tab of the web interface.
2. Set the period, balance and fees in `config_tester.json`:
   ```json
   {
     "name_comment": "first_test",
     "InitialBalance": 1000.0,
     "StartDate": "2026-01-01T00:00:00",
     "EndDate": "2026-03-01T00:00:00",
     "WarmupDays": 30,
     "MakerFee": 0.00036,
     "TakerFee": 0.001,
     "UpdateData": true,
     "parameter_mining": []
   }
   ```
3. Run the test from the tester tab or from the console:
   ```bash
   ./hb_c --run-tester                                        # Linux / macOS
   hb_c.exe --run-tester                                      # Windows (or manage_tester.bat)
   ./hb_c --run-report-optimizer tester/report/first_test     # rebuild the optimizer report
   ```
4. Open the HTML report from `tester/report/first_test`.

📖 [Full backtester description →](https://hamster-bot.com/en/tester)

---

## API and MCP

- **HTTP API:** settings, strategies, exchange keys, positions and orders, logs and the backtester. [Documentation →](https://hamster-bot.com/en/api/http)
- **MCP server:** connect Claude or another MCP client, and the assistant can check your bots, change strategies and run research in the backtester. [Setup guide →](https://hamster-bot.com/en/api/mcp)

MCP is off by default. Turn it on in `settings_program.json` with `"use_mcp": true`, then connect Claude Code:

```bash
claude mcp add --transport http hamster-bot http://127.0.0.1:<port>/mcp --header "Authorization: Bearer <api_token>"
```

> ⚠️ The token gives full access, including trading and exchange keys, and there is no read-only mode. Keep it like a password and start with a demo account.

---

## Videos

The videos are in Russian; YouTube can show auto-translated subtitles where they are available.

- [First launch of the trading bot](https://youtu.be/hHa0eE0yTw4) · [Overview and first launch on Windows](https://youtu.be/ADfdh_iZUzE)
- [Installing the bot on a Linux server](https://youtu.be/jxb6aZQwtN4) · [Updating the bot on Linux](https://youtu.be/FJgu7OfgUWU)
- [Claude with MCP in hamster-bot: setup and examples](https://youtu.be/C5v2Zm_2jPg)
- Backtester: [1/4 Strategy tester](https://youtu.be/DlngicoNcbw) · [2/4 Portfolio backtest and optimizer](https://youtu.be/_bCpws3F-SE) · [3/4 Heatmaps](https://youtu.be/52gtXYhO6ho) · [4/4 Searching pairs](https://youtu.be/fMWA-8PiP8U)
- [Trading on TradingView alerts (Webhook URL)](https://youtu.be/cCvdnAOJl7k)
- [Take-Profit, Stop-Loss and Trailing Stop settings](https://youtu.be/6-oZ-Ub5uto)

More: [hamster-bot.com/en/video](https://hamster-bot.com/en/video).

---

## Contacts

| | |
|---|---|
| 👤 **Developer**: questions, custom development | [@dreamcast2](https://t.me/dreamcast2) |
| 💬 **Telegram chat in English** | [@hamster_EN](https://t.me/hamster_EN) |
| 📢 **Telegram channel**: news and updates | [@bothamster](https://t.me/bothamster) |
| ▶️ **YouTube** | [@hamster-bot](https://www.youtube.com/@hamster-bot) |
| 🌐 **Website** | [hamster-bot.com](https://hamster-bot.com/en?utm_source=github&utm_medium=readme) |

---

Crypto trading involves risk of loss. The bot automates a strategy and does not guarantee profit. Backtest results do not guarantee future returns.
