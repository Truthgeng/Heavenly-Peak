# Heavenly Peak

A murim cultivation game that lives entirely inside one Gno realm.

- **Play:** https://heavenly-peak.vercel.app (connect Adena on Gno.land mainnet, one click per move)
- **Realm on mainnet (gnoland-1):** https://gno.land/r/g1epvcc6n6euswfqqu4y222acx0xhnzm9hy76z0z/heavenlypeak
- **Realm on Onyx testnet:** https://gnoweb.onyx.testnets.gno.land/r/g1epvcc6n6euswfqqu4y222acx0xhnzm9hy76z0z/heavenlypeak (play it at https://heavenly-peak.vercel.app/?net=testnet)
- **Realm path:** `gno.land/r/g1epvcc6n6euswfqqu4y222acx0xhnzm9hy76z0z/heavenlypeak`

Three sects fight over the Heavenly Peak: the **Mount Hua Sect**, the **Tang Clan** and the **Heavenly Demon Cult**. You join a sect, go into closed-door cultivation to gather qi, and decide when to come out and bank it. Stay in too long and two things can happen: your meridians overflow (qi deviation), or a rival from another sect ambushes you and walks off with half your qi.

All rules and state live in the realm. There is no server and no database. The realm's `Render` page is a complete view of the game on gno.land: the map, every player's cultivation path and the live list of who is in seclusion are drawn as SVG inside the realm.

The play page in `web/` is a single static HTML file. It holds no game logic: it reads the realm through the Gno.land RPC (`vm/qeval` calls to the realm's own rule functions) and sends each move to Adena as a `MsgCall`, so players never need `gnokey`.

## How to play

| Action | What it does |
|---|---|
| `Join(name, sect)` | Enter the murim. `sect` is `hua`, `tang` or `demon`. |
| `Seclude()` | Start closed-door cultivation. Qi gathers every block. |
| `Emerge()` | Leave seclusion and bank the qi. Past your capacity you suffer qi deviation: you keep only half your capacity and are wounded for 50 blocks. |
| `Breakthrough()` | Spend banked qi to rise one stage. |
| `Ambush(target)` | Attack a rival from another sect who is in seclusion. If your power beats their defense you steal half their unbanked qi and break their seclusion. If not, you are wounded and pay them 10% of your banked qi. |
| `Guard(target)` | Stand watch over a sect-mate in seclusion. Half your power is added to their defense. |

Stages: Mortal, Body Tempering, Qi Condensation, Foundation Establishment, Core Formation, Nascent Soul, Heavenly Ascension.

| Stage | Qi per block | Seclusion capacity | Breakthrough cost |
|---|---|---|---|
| Mortal | 2 | 120 | 60 |
| Body Tempering | 3 | 300 | 150 |
| Qi Condensation | 4 | 600 | 300 |
| Foundation Establishment | 5 | 1100 | 550 |
| Core Formation | 6 | 1800 | 900 |
| Nascent Soul | 7 | 2800 | 1400 |

Power = (stage + 1) x 100 + banked qi / 5.

The sect with the most total stages holds the Peak, and its flag flies on the summit. Anyone who reaches Heavenly Ascension is carved on the Ascension Stele for good.

## Why it works this way

Gno has no built-in randomness, and anything computed from public state can be predicted by someone reading the source. So the risk in Heavenly Peak comes from other players, not from dice. Every block you stay in seclusion makes you richer and a juicier target. The only way to stay safe is to emerge early, or get your sect-mates to guard you.

## Pages

- `/` the Peak: live map, sect standings, everyone in seclusion with Ambush and Guard links, leaderboard, Ascension Stele, chronicle
- `:c/<name>` a cultivator's page with their cultivation path drawn out
- `:chronicle` the last 40 events in the murim

## Files

- `game.gno`: state, rules and the six player actions
- `render.gno`: the pages
- `svg.gno`: the live sect atlas and cultivation path, drawn on-chain as self-contained SVG
- `graphics_test.gno`: checks summit control, seclusion warnings, and visual stage states
- `web/index.html`: the play page (connect Adena, one-click moves, live state)
- `game_test.gno`: tests for joining, seclusion, qi deviation, breakthroughs, ascension, ambushes, guards, peak control and rendering

Built for the Gnome Tavern Hackathon. Deployed on the Onyx testnet and on Gno.land mainnet with the same package path.
