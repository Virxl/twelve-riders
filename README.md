# Guildmoor

A fantasy idle game built around guilds. Rebuild a town, join or create a guild, and work together toward a big raid boss every week. Until version 0.19 the game was called Guildhold.

![The town and the upgrades](docs/hideout.png)

**This is an early test version.** Guilds are online: every member is a real player, and there are no computer players. Everything else is saved on your device, and with an account also on our server. You can play without a connection.

## Download and play

1. Open the [latest release](../../releases/latest) and download the Windows zip.
2. Unzip it anywhere and start the program in it. There is nothing to install.
3. The game isn't signed yet, so Windows may show "Windows protected your PC". Click "More info", then "Run anyway".

It needs 64-bit Windows 10 or 11, or 64-bit Linux.

**On Linux:** download the zip with "linux" in its name, unzip it into a folder of your own and start `Guildmoor.x86_64`. If it doesn't start, allow it to run as a program first: right-click it, Properties, or `chmod +x Guildmoor.x86_64`.

**On Android (test):** open the latest release on your phone and download the file that ends in `.apk`. Android asks whether your browser may install apps: allow it for this one. It needs Android 7 or newer on a 64-bit phone, and you hold the phone upright. In Settings, Display you can change that to sideways. It is still a test version, tried on few phones so far. If you have a version older than 0.19, install the new one over it by hand once. After that it updates itself.

From version 0.13 on, the game for Windows and Linux updates itself. When it starts it asks this page for a newer version, downloads it and restarts. It only accepts updates signed by us, and sends nothing about you. You can turn this off in Settings, Game. The Android app does the same from version 0.19 on: it downloads the new version on Wi-Fi, and Android asks you to confirm it.

## What is in version 0.22

- **Made for the phone.** Held upright, the game has a layout of its own: tabs at the foot, upgrades on a sheet you pull up, and everything in reach of your thumb. It vibrates a little when you tap, buy and attack, which you can turn off. On the PC nothing changes.
- **One login for every device.** Create an account with a login name and a password, and play the same characters on your PC and your phone. You can also play without one.
- **Guilds.** Create a guild with a banner, a message, ranks, a member list with weekly contributions, chat and a guild shop. Every member is a real player, so you can find a guild, ask to join, or invite somebody by name. You don't need an account for it. The guild server keeps your character's name, look and power, and what you do in your guild. You can report messages and block players, and leaders and officers can mute somebody for a day.
- **A town that grows.** Twenty businesses, each with four looks that you reach by levelling it. Day turns to night, and sometimes it rains or snows.
- **Town events.** Two a week, the same for all players. Each makes something better for a few days, such as double income for food businesses, and has three small goals.
- **A big raid every week.** The guild picks a boss, gathers Food, Potions and Shields over a few days, and then everybody attacks the same boss until its health is gone. Each of the twelve bosses has a place of its own. A raid that isn't finished in its week goes on.
- **Raid fights.** Each class has a special attack that charges up as you attack, and sometimes the boss shows a weak spot to hit for more damage.
- **Guild tasks.** Three smaller tasks at a time, sized to what the members who are playing can do in about 45 minutes. Each one gives the guild a bonus, such as more raid damage or more income, and fills the weekly chest, which every member may open.
- **Weekly ranking.** The most active guilds of the week. A finished task gives a point and a won raid three, and tasks are as large as the guild, so a small one can win. When the week ends, active guilds get guild coins and the first three a medal.
- **Guild hall.** Everybody donates, and each building helps every member for good.
- **Equipment and crafting.** Weapon, helmet, armor, boots, ring and amulet. The three highest tiers come only from raids. Your character wears what you made, in the town and in raids.
- **Improving equipment.** Every item can be improved up to +10. It always works, and part of it carries over to the next item. Old items can be melted into materials.
- **Pets.** Twelve to collect, from goals, rare finds and raid bosses. Each one gives a small bonus, and the one you take along follows you and gains levels.
- **Expeditions.** Send pets out for half an hour to eight hours. They bring back materials and gold, and wait until you collect.
- **Collection log.** Shows what is still missing and where it comes from. Finished pages give rewards, and the hard ones give a lasting bonus.
- **Achievements.** 35 of them, from the first prestige to a full collection log.
- **Business mastery.** From the fifth prestige on, a business gains mastery over time, also while you are away. You keep it when you prestige.
- **Prestige.** Asks for gold earned in all. Your gold, businesses and lockpick start over, and you earn several times as much for good.

## How to play

1. Click the treasure chest for gold, or hold the button down. A sign at the top says what to do next.
2. Buy a better lockpick and open businesses on **Upgrades**.
3. Join a guild or create one, then start this week's raid: bring supplies and attack. You save up to 10 attacks, and one comes back every 10 minutes.
4. Finish guild tasks for bonuses, and spend what you earn on raid training, equipment and the guild hall.
5. Finish goals and collection log pages. Pick a class, Ranger, Mage or Knight, and change it at any time.

![A guild fights the boss of the week](docs/raid.png)

## Controls

Click an icon to open a menu. Close it with X, Esc, the same icon or a click outside.

| Key | What it does |
|---|---|
| Space | Does the next step |
| 1 to 6 | Upgrades, Guild, Raid, Equipment, Goals, Settings |
| E | Deal with a visitor on the road |
| F11 | Full screen on or off |

Settings, "View" turns the game into a slim strip along the bottom of the desktop.

## Report a problem

Use **Send feedback** in Settings, Game, or open an [issue](../../issues), and say what you did, what happened, and what you expected. A screenshot helps. Tell us too if something was confusing, slow or boring: that is what this version is for.

To play the same characters on several devices, press "Log in" on the title screen and create an account: a login name and a password, no email. Keep the recovery code you are shown, it is the only way back if you forget the password. You can also play without an account.

Your characters are saved in `%APPDATA%\Guildhold`, which still has the old name of the game. Characters from version 0.7 and earlier are copied there from `%APPDATA%\Godot\app_userdata\Twelve Fires` on the first start. To start over completely, delete both folders.

## Run it from the source

Made with [Godot 4.8](https://godotengine.org). Open `game/project.godot`, or run `godot --path game`. How the game is built, its rules and its checks are in [game/README.md](game/README.md); names and terms are in [GUILD.md](GUILD.md).

To build the Windows program, install the export templates in Godot and run `godot --headless --path game --export-release Windows Guildmoor.exe`.

The source is here to read and to test. It has no open source license, so all rights are reserved.
