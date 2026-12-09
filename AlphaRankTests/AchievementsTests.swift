import XCTest
@testable import AlphaRank

final class AchievementsTests: XCTestCase {
    private func completed(count: Int = 8, champion: Int = 1, mode: RankingMode = .classic, source: ListSource = .blank) -> RankList {
        let items = (1...count).map { Item(id:"i\($0)",name:"Item \($0)",seed:$0) }
        return RankList(title:"Test",emoji:"",category:.other,status:.done,mode:mode,items:items,
                        order:["i\(champion)"] + items.map(\.id).filter { $0 != "i\(champion)" }, source:source)
    }
    private func has(_ id: AchievementID, profile: Profile = Profile(), lists: [RankList] = [], event: AchievementEvent = .none) -> Bool {
        evaluateAchievements(profile:profile,lists:lists,event:event).contains(id)
    }
    func testFirstDuel() { XCTAssertTrue(has(.firstDuel,event:.duel)); XCTAssertFalse(has(.firstDuel)) }
    func testFirstAlpha() { XCTAssertTrue(has(.firstAlpha,lists:[completed()])); XCTAssertFalse(has(.firstAlpha)) }
    func testNoRegrets() {
        var list = completed()
        XCTAssertTrue(has(.noRegrets,lists:[list]))
        list.undos = 1
        XCTAssertFalse(has(.noRegrets,lists:[list]))
        list.undos = 0
        list.duels = [Duel(aId:"i1",bId:"i2",winnerId:nil,decisionMs:0,mode:.classic,kind:.rank,round:1)]
        XCTAssertFalse(has(.noRegrets,lists:[list]))
        list.duels[0].voided = true
        XCTAssertTrue(has(.noRegrets,lists:[list]))
    }
    func testPhotoFinish() {
        var p = Profile(); p.totals.ties = 9
        XCTAssertFalse(has(.photoFinish,profile:p)); p.totals.ties = 10; XCTAssertTrue(has(.photoFinish,profile:p))
    }
    func testRunItBack() { XCTAssertTrue(has(.runItBack,event:.rematchChanged)); XCTAssertFalse(has(.runItBack,event:.duel)) }
    func testUnderdog() { XCTAssertTrue(has(.underdog,lists:[completed(champion:5)])); XCTAssertFalse(has(.underdog,lists:[completed(champion:4)])) }
    func testTrueToSeed() { XCTAssertTrue(has(.trueToSeed,lists:[completed()])); XCTAssertFalse(has(.trueToSeed,lists:[completed(champion:2)])) }
    func testBigBracket() { XCTAssertTrue(has(.bigBracket,lists:[completed(count:32)])); XCTAssertFalse(has(.bigBracket,lists:[completed(count:31)])) }
    func testRankingMachine() {
        var p = Profile(); p.totals.listsDone = 9
        XCTAssertFalse(has(.rankingMachine,profile:p)); p.totals.listsDone = 10; XCTAssertTrue(has(.rankingMachine,profile:p))
    }
    func testDuelist() {
        var p = Profile(); p.totals.duels = 499
        XCTAssertFalse(has(.duelist,profile:p)); p.totals.duels = 500; XCTAssertTrue(has(.duelist,profile:p))
    }
    func testOnARoll() {
        var p = Profile(); p.streak.count = 6
        XCTAssertFalse(has(.onARoll,profile:p)); p.streak.count = 7; XCTAssertTrue(has(.onARoll,profile:p))
    }
    func testYourTurn() { XCTAssertTrue(has(.yourTurn,event:.challengeSent)); XCTAssertFalse(has(.yourTurn)) }
    func testChallengeAccepted() { XCTAssertTrue(has(.challengeAccepted,lists:[completed(source:.challenge)])); XCTAssertFalse(has(.challengeAccepted,lists:[completed()])) }
    func testTwinTaste() { XCTAssertTrue(has(.twinTaste,event:.compared(matchPercent:90))); XCTAssertFalse(has(.twinTaste,event:.compared(matchPercent:89))) }
    func testClash() { XCTAssertTrue(has(.clash,lists:[completed(source:.champions)])); XCTAssertFalse(has(.clash,lists:[completed()])) }
    func testBlitzChampion() { XCTAssertTrue(has(.blitzChampion,lists:[completed(mode:.blitz)])); XCTAssertFalse(has(.blitzChampion,lists:[completed(count:7,mode:.blitz)])); XCTAssertFalse(has(.blitzChampion,lists:[completed()])) }
    func testAwardsOnlyOnce() {
        var p = Profile(); p.totals.duels = 1; p.achievements["first_duel"] = 123
        XCTAssertFalse(has(.firstDuel,profile:p,event:.duel))
        XCTAssertEqual(AchievementID.allCases.count,16)
        var archived = completed(); archived.status = .archived; archived.completedAt = 1
        XCTAssertTrue(has(.firstAlpha,lists:[archived]))
        var draft = completed(); draft.status = .draft
        XCTAssertFalse(has(.firstAlpha,lists:[draft]))
    }
    func testLevelThresholdsAndStars() {
        let expected = [0,100,300,600,1000,1500,2100,2800,3600,4500]
        for (index,xp) in expected.enumerated() {
            XCTAssertEqual(levelThreshold(index+1),xp)
            XCTAssertEqual(levelProgress(xp:xp).level,index+1)
            XCTAssertEqual(levelProgress(xp:xp).progress,0)
        }
        XCTAssertEqual(levelProgress(xp:99).level,1)
        XCTAssertEqual(levelProgress(xp:299).level,2)
        XCTAssertEqual(levelProgress(xp:5999).stars,0)
        XCTAssertEqual(levelProgress(xp:6000).stars,1)
        XCTAssertEqual(levelProgress(xp:8000).stars,2)
        XCTAssertEqual(levelProgress(xp:-1).level,1)
        XCTAssertEqual(experience(for:.duel),10); XCTAssertEqual(experience(for:.completed),50)
        XCTAssertEqual(experience(for:.challengeCompleted),30); XCTAssertEqual(experience(for:.comparison),20)
    }
    func testLocalDayStreakAndDST() throws {
        var calendar = Calendar(identifier:.gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier:"America/New_York"))
        func date(_ day: Int, _ hour: Int) throws -> Date {
            try XCTUnwrap(calendar.date(from:DateComponents(year:2026,month:3,day:day,hour:hour)))
        }
        let first = streakAfterDuel(Streak(),at:try date(7,23),calendar:calendar)
        XCTAssertEqual(first,Streak(count:1,lastDay:"2026-03-07"))
        let next = streakAfterDuel(first,at:try date(8,23),calendar:calendar)
        XCTAssertEqual(next,Streak(count:2,lastDay:"2026-03-08"))
        XCTAssertEqual(streakAfterDuel(next,at:try date(8,23),calendar:calendar),next)
        XCTAssertEqual(currentStreak(next,at:try date(9,12),calendar:calendar),2)
        XCTAssertEqual(currentStreak(next,at:try date(10,12),calendar:calendar),0)
        XCTAssertEqual(streakAfterDuel(next,at:try date(10,12),calendar:calendar),Streak(count:1,lastDay:"2026-03-10"))
    }
}
