// Rule checks that run on the build Mac without a simulator:
//   swiftc Sources/Core/*.swift Sources/Config/GameConfig.swift .github/scripts/checks/main.swift
import Foundation

var failures = 0
func check(_ condition: Bool, _ name: String) {
    print(condition ? "ok      \(name)" : "FAILED  \(name)")
    if !condition { failures += 1 }
}

func run(_ simulation: GameSimulation, seconds: Double) {
    for _ in 0..<Int(seconds * 20) { simulation.step(0.05, move: .zero) }
}

/// A castle that can't fall, for testing long runs.
var sturdy = GameConfig.standard
sturdy.castle.maxHP = 1e9
let waveSeconds = sturdy.difficulty.waveSeconds

// Field, backpack and skins grow with the waves.
let long = GameSimulation(config: sturdy, bestToBeat: 0)
long.step(0.05, move: .zero)
// Count open cells, ripe or not: the hero cuts a few from the starting spot.
let openAtStart = long.cellGrowth.filter { $0 < .infinity }.count
check(openAtStart == 14 * 14 && long.carryCap == 20, "starts with 14 x 14 cells and 20 bundles")
let startEdge = long.walkableMax
run(long, seconds: waveSeconds * 3)
check(long.wave == 4 && long.carryCap == 26 && long.walkableMax.x > startEdge.x, "wave 4 opens land and carries 26")
run(long, seconds: 5)
let grid = sturdy.field.gridSize
let newLand = long.cellGrowth.indices.filter { long.isOpen($0) && ($0 % grid >= 14 || $0 / grid >= 14) }
check(newLand.count == 16 * 16 - 14 * 14 && newLand.allSatisfy { long.cellGrowth[$0] == 0 }, "new land ripens")
let early = long.drainEvents()
check(!early.contains { if case .skinsUpgraded = $0 { return true } else { return false } }, "no new skins before wave 11")
long.spawnUnit(.archer)
run(long, seconds: waveSeconds * 7)
check(long.wave == 11 && long.skinTier == 1, "wave 11 wears skin tier 1")
check(long.units.allSatisfy { $0.skinTier == 1 }, "living allies change skins")
run(long, seconds: waveSeconds * 4)
check(long.carryCap == 50 && long.cellGrowth.allSatisfy { $0 < .infinity }, "the last stage opens the whole grid")

// Last stand.
var fragile = GameConfig.standard
fragile.castle.maxHP = 5
fragile.castle.damage = 0
let doomed = GameSimulation(config: fragile, bestToBeat: 0)
while doomed.lastStandOffers == 0 && doomed.elapsed < 200 { doomed.step(0.05, move: .zero) }
check(doomed.lastStandOffers == 1 && doomed.castleHP >= 1 && !doomed.isOver, "last stand is offered before the castle falls")
let royal = fragile.lastStand.boosts[2]
let before = doomed.units.count
doomed.apply(royal.rescue)
check(doomed.units.count == before + 7 && doomed.castleHP > 3, "royal rescue adds 7 troops and repairs")
check(Set(doomed.units.map(\.homeSlot)).count == doomed.units.count, "reinforcements get their own places")

let video = GameSimulation(config: fragile, bestToBeat: 0)
video.castleHP = 1
video.apply(fragile.lastStand.videoReward)
check(video.units.filter { $0.kind == .unit(.militia) }.count == 3 && video.castleHP == 2, "the video reward adds 3 militia and repairs 20%")

// Enemies walk down the lane, turn, and reach the castle.
var peaceful = GameConfig.standard
peaceful.castle.damage = 0
let siege = GameSimulation(config: peaceful, bestToBeat: 0)
run(siege, seconds: 45)
check(siege.castleHP < siege.castleMaxHP, "enemies reach the castle from the lane")

// Skills.
let magic = GameSimulation(config: sturdy, bestToBeat: 0)
run(magic, seconds: 14)
check(!magic.enemies.isEmpty, "enemies arrive")
check(magic.use(.frost) && !magic.use(.frost), "a skill cools down")
let frozenAt = magic.enemies.map(\.position)
magic.step(0.05, move: .zero)
check(Array(magic.enemies.map(\.position).prefix(1)) == Array(frozenAt.prefix(1)), "frost stops enemies")
run(magic, seconds: 7)
check(!magic.isActive(.frost), "frost ends")
magic.use(.goldRush)
check(magic.coinMultiplier == 2, "gold rush doubles coins")
magic.use(.shield)
let hp = magic.castleHP
run(magic, seconds: 9)
check(magic.castleHP == hp, "shield protects the castle")

// Bosses, coins on the ground and the end of a wave.
func arrived(_ simulation: GameSimulation) -> Bool { simulation.enemies.contains { $0.kind == .enemy(.boss) } }
let hunt = GameSimulation(config: sturdy, bestToBeat: 0)
run(hunt, seconds: waveSeconds * 9 - 1)
check(!arrived(hunt), "no boss before wave 10")
run(hunt, seconds: 1.5)
check(hunt.wave == 10 && arrived(hunt), "wave 10 brings a boss")
let payer = GameSimulation(config: sturdy, bestToBeat: 0)
let purse = payer.coins
payer.dropCoin(5, at: Vec2(0, 0))
check(payer.coins == purse && payer.looseCoins.count == 1, "enemy coins lie on the ground")
payer.startFever()
run(payer, seconds: 2)
check(payer.coins >= purse + 5 && payer.looseCoins.isEmpty, "coins fly to the hero when a wave ends")

// Village, roads and the army limit.
let town = GameSimulation(config: sturdy, bestToBeat: 0)
check(town.openRoads.count == 1 && town.armyCapacity == 12, "a run starts with one road and 12 army places")
town.delivered = sturdy.village.deliveries[1]
run(town, seconds: 0.1)
check(town.villageLevel == 2 && town.openRoads.count == 2 && town.armyCapacity == 16, "village level 2 opens a road and adds places")
town.coins = 10_000
while town.purchase(.unit(.militia)) {}
check(town.units.count == town.armyCapacity && town.state(of: .unit(.militia)) == .maxedOut, "the army stops at its limit")

// Archer towers.
let fort = GameSimulation(config: sturdy, bestToBeat: 0)
fort.delivered = sturdy.village.deliveries[2]
run(fort, seconds: 0.1)
check(fort.towers.count == sturdy.towers.spots.count, "a full village has every archer tower")
var towerShots = 0
for _ in 0..<1_200 {
    fort.step(0.05, move: .zero)
    for case .towerShot in fort.drainEvents() { towerShots += 1 }
}
check(towerShots > 0, "archer towers shoot at enemies")
let firstTowerDamage = fort.towerDamage, firstTowerInterval = fort.towerInterval
while fort.wave < 11, !fort.isOver { fort.step(0.05, move: .zero) }
check(fort.isOver || (fort.towerDamage > firstTowerDamage && fort.towerInterval < firstTowerInterval), "towers get stronger with every new look")

// Healers and alchemists.
let camp = GameSimulation(config: sturdy, bestToBeat: 0)
camp.spawnUnit(.guardian)
camp.spawnUnit(.healer)
camp.units[0].hp = 100
run(camp, seconds: 3)
check(camp.units[0].hp > 100, "healers heal")

// Playing as a soldier.
let hero = GameSimulation(config: sturdy, bestToBeat: 0)
hero.spawnUnit(.guardian)
let soldier = hero.units[0]
hero.takeControl(of: soldier.id)
let post = soldier.position
for _ in 0..<20 { hero.step(0.05, move: Vec2(0, 1)) }
check(soldier.position.distance(to: post) > 1.5, "the joystick moves the soldier")
run(hero, seconds: 40)
check(hero.delivered > 0, "the farmer works alone meanwhile")
soldier.hp = 0
hero.step(0.05, move: .zero)
check(hero.controlledID == nil, "control returns when the soldier falls")

// The second farmer.
let estate = GameSimulation(config: sturdy, bestToBeat: 0)
run(estate, seconds: waveSeconds * Double(sturdy.helper.firstWave - 1) - 1)
let earlyPlaces = estate.armyCapacity
check(estate.wave == sturdy.army.lateWave - 1 && earlyPlaces < 30, "fewer than 30 army places before wave \(sturdy.army.lateWave)")
check(estate.helper == nil, "the player's farmer is alone before wave \(sturdy.helper.firstWave)")
run(estate, seconds: 2)
check(estate.helper != nil, "wave \(sturdy.helper.firstWave) brings a second farmer")
check(estate.armyCapacity == 30, "wave \(sturdy.army.lateWave) makes room for 30 soldiers")
estate.coins = 1_000_000
while estate.purchase(.unit(.militia)) {}
check(estate.units.count == 30 && Set(estate.units.map(\.homeSlot)).count == 30, "all 30 soldiers have their own place")
let deliveredAlone = estate.delivered
run(estate, seconds: 60)
check(estate.delivered > deliveredAlone + 20, "the second farmer cuts and delivers without the player")

// Going on after a loss.
let lost = GameSimulation(config: fragile, bestToBeat: 0)
while !lost.isOver && lost.elapsed < 300 { lost.step(0.05, move: .zero) }
lost.continueRun()
check(!lost.isOver && lost.castleHP > 0 && lost.units.count == 3, "a lost run can continue")
lost.castleHP = 0
lost.step(0.05, move: .zero)
check(lost.isOver && !lost.canContinue, "only once per run")

// The curve climbs in small steps.
let ramp = DifficultyCurve(config: .init())
let soldierLike = FighterStats(maxHP: 100, damage: 10, attackInterval: 1, range: 1, moveSpeed: 1, radius: 0.3)
check((1..<200).allSatisfy { wave in
    let now = ramp.scaled(soldierLike, wave: wave), next = ramp.scaled(soldierLike, wave: wave + 1)
    return next.maxHP >= now.maxHP && next.maxHP / now.maxHP < 1.16 && next.damage >= now.damage && next.damage / now.damage < 1.1
}, "enemies never jump by more than a small step from wave to wave")

check(ramp.scaled(soldierLike, wave: 120).maxHP > ramp.scaled(soldierLike, wave: 90).maxHP
    && ramp.scaled(soldierLike, wave: 120).damage > ramp.scaled(soldierLike, wave: 90).damage, "enemies keep growing in very long runs")

// Raiders of the castle.
var raided = sturdy
raided.enemies = raided.enemies.mapValues { enemy in
    var enemy = enemy
    if !enemy.isRaidingCastle { enemy.spawnWeight = 0 }
    enemy.unlockWave = 1
    return enemy
}
let raid = GameSimulation(config: raided, bestToBeat: 0)
var castleHits = 0
for _ in 0..<600 {
    raid.step(0.05, move: .zero)
    for case .castleHit in raid.drainEvents() { castleHits += 1 }
}
check(castleHits > 0 && raid.enemies.count < 12, "raiders hit the castle once and are gone")

// Difficulty: a simple player without gems should get past wave 30, but not live forever.
func simplePlayer() -> Int {
    let game = GameSimulation(config: .standard, bestToBeat: 0)
    let order: [PurchaseAction] = [.unit(.militia), .unit(.archer), .upgradeCastle, .unit(.guardian), .unit(.archer), .unit(.alchemist),
                                   .unit(.healer), .upgradeCastle, .unit(.guardian)]
    var next = 0
    while !game.isOver && game.wave < 80 {
        if game.castleHP < game.castleMaxHP / 2 { game.purchase(.healCastle) }
        let action = order[next % order.count]
        if game.purchase(action) || game.state(of: action) == .maxedOut { next += 1 }
        // Harvests well, but only 70% of the time.
        game.step(0.05, move: game.elapsed.truncatingRemainder(dividingBy: 10) < 7 ? game.farmerMove() : .zero)
        _ = game.drainEvents()
    }
    return game.wave
}
// Single runs differ a lot by luck, so the middle of a few runs would too. Many runs give a steady answer.
let playedRuns = 25
let reached = [Int](unsafeUninitializedCapacity: playedRuns) { waves, count in
    let slots = waves
    DispatchQueue.concurrentPerform(iterations: playedRuns) { slots[$0] = simplePlayer() }
    count = playedRuns
}.sorted()
let middle = reached[playedRuns / 2]
print("a simple player reached waves \(reached), middle \(middle)")
check(middle >= 26 && middle <= 50, "a simple player reaches about wave 30 to 50")

// Sound.
check(SoundEffect.allCases.allSatisfy { effect in
    SoundSynth.variants(of: effect).allSatisfy { !$0.isEmpty && $0.allSatisfy { $0.isFinite && abs($0) <= 1 } }
}, "every sound is finite and not too loud")

// Wallet.
let suite = "HarvestKeepChecks"
let defaults = UserDefaults(suiteName: suite)!
defaults.removePersistentDomain(forName: suite)
let wallet = PlayerProfile(defaults: defaults)
wallet.giveWelcomeGift(150)
wallet.giveWelcomeGift(150)
check(wallet.gems == 150, "welcome gift is given once")
check(!wallet.spend(200) && wallet.gems == 150, "can't overspend")
check(wallet.credit(1000, transaction: 7) && !wallet.credit(1000, transaction: 7) && wallet.gems == 1150, "a purchase is paid out once")
check(wallet.spend(400) && PlayerProfile(defaults: defaults).gems == 750, "gems survive a restart")
wallet.refund(transaction: 7)
wallet.refund(transaction: 7)
check(wallet.gems == 0, "a refund never goes below zero and counts once")
defaults.set(Data(#"{"gems":42}"#.utf8), forKey: "playerProfile")
let older = PlayerProfile(defaults: defaults)
check(older.gems == 42 && older.isGiftReady() && older.wardrobe == Wardrobe() && !older.wasAskedAboutReminders, "older saves keep their gems")

// Daily gift.
let london = TimeZone(identifier: "Europe/London")!
func moment(_ month: Int, _ day: Int, _ hour: Int) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = london
    return calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour))!
}
check(DailyGift.day(of: moment(3, 29, 23), timeZone: london) == DailyGift.day(of: moment(3, 28, 1), timeZone: london) + 1
    && DailyGift.day(of: moment(3, 29, 0), timeZone: london) == DailyGift.day(of: moment(3, 29, 23), timeZone: london), "summer time keeps the days in order")
let someday = Date(timeIntervalSince1970: 1_800_000_000)
let gift = GemConfig().dailyGift
check(gift == 5 && older.claimGift(gift, at: someday) && !older.claimGift(gift, at: someday) && older.gems == 47, "the daily gift is given once a day")
check(!older.isGiftReady(at: someday.addingTimeInterval(-86_400)), "turning the clock back brings no second gift")
check(PlayerProfile(defaults: defaults).claimGift(gift, at: someday.addingTimeInterval(86_400)), "the next day brings a new gift")

// Unlocks and skins.
let shopper = PlayerProfile(defaults: defaults)
shopper.toggleWearing(.farmerSkin)
check(!shopper.wears(.farmerSkin), "a skin must be owned to be worn")
shopper.unlock([.removeAds, .farmerSkin])
check(shopper.owns(.removeAds) && shopper.wardrobe == Wardrobe(farmer: true), "a bought skin is worn right away")
shopper.toggleWearing(.farmerSkin)
shopper.unlock([.farmerSkin])
check(!PlayerProfile(defaults: defaults).wears(.farmerSkin) && PlayerProfile(defaults: defaults).owns(.farmerSkin), "restoring doesn't put a skin back on")
shopper.revoke([.farmerSkin])
check(!shopper.owns(.farmerSkin) && shopper.owns(.removeAds), "a refund takes only what was refunded")

// Reminders.
var clock = Calendar(identifier: .gregorian)
clock.timeZone = london
let noon = moment(6, 10, 12)
let claimed = ReminderPlan.entries(from: noon, isGiftClaimed: true, calendar: clock)
let waiting = ReminderPlan.entries(from: noon, isGiftClaimed: false, calendar: clock)
check(claimed.count == 6 && claimed.allSatisfy { $0.date.timeIntervalSince(noon) > 86_400 }, "no reminder on a day whose gift was collected")
check(waiting.count == 7 && waiting[0].date == moment(6, 10, 18), "a waiting gift is mentioned the same evening")
check(Set(waiting.map(\.date)).count == waiting.count, "never two reminders on one day")
check(ReminderPlan.entries(from: moment(6, 10, 18), isGiftClaimed: false, calendar: clock).count == 6, "no reminder right after playing")
defaults.removePersistentDomain(forName: suite)

// Ad pacing.
var pacing = AdPacing()
let now = Date()
pacing.runFinished()
check(!pacing.isAdDue(at: now), "no ad after the first run")
pacing.runFinished()
check(pacing.isAdDue(at: now), "ad after the second run")
check(!pacing.isAdDue(at: now, hasRemovedAds: true), "never an ad after Remove Ads")
pacing.adShown(at: now)
pacing.runFinished()
pacing.runFinished()
check(!pacing.isAdDue(at: now.addingTimeInterval(60)) && pacing.isAdDue(at: now.addingTimeInterval(181)), "at least 3 minutes between ads")

print(failures == 0 ? "All rule checks passed" : "\(failures) rule checks failed")
exit(failures == 0 ? 0 : 1)
