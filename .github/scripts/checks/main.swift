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
let earned = long.drainEvents().reduce(0) { sum, event in
    if case .gemsEarned(let amount) = event { return sum + amount } else { return sum }
}
check(earned == 20, "waves 6 and 11 give free gems")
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
check(PlayerProfile(defaults: defaults).gems == 42, "older saves keep their gems")
defaults.removePersistentDomain(forName: suite)

// Ad pacing.
var pacing = AdPacing()
let now = Date()
pacing.runFinished()
check(!pacing.isAdDue(at: now), "no ad after the first run")
pacing.runFinished()
check(pacing.isAdDue(at: now), "ad after the second run")
pacing.adShown(at: now)
pacing.runFinished()
pacing.runFinished()
check(!pacing.isAdDue(at: now.addingTimeInterval(60)) && pacing.isAdDue(at: now.addingTimeInterval(181)), "at least 3 minutes between ads")

print(failures == 0 ? "All rule checks passed" : "\(failures) rule checks failed")
exit(failures == 0 ? 0 : 1)
