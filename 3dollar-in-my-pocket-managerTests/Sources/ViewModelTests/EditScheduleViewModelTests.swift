import Combine
import XCTest

@testable import _dollar_in_my_pocket_manager

final class EditScheduleViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1678_TC1_켜진요일이없을때요일을켜면_시작종료가현재시각의정시다() throws {
        let viewModel = try makeViewModel(appearanceDays: [], now: makeDate(hour: 14, minute: 37))

        viewModel.input.didTapDayOfTheWeek.send(.wednesday)

        let wednesday = try XCTUnwrap(appearanceDay(.wednesday, in: viewModel))
        XCTAssertEqual(wednesday.openingHours.startTime, "14:00")
        XCTAssertEqual(wednesday.openingHours.endTime, "14:00")
    }

    func test_TH1678_TC2_앞요일이켜져있으면_가장가까운앞요일의시간을복사한다() throws {
        let viewModel = try makeViewModel(appearanceDays: [
            makeDay(.monday, start: "09:00", end: "12:00", location: "월요일 장소"),
            makeDay(.tuesday, start: "11:00", end: "15:00", location: "화요일 장소"),
            makeDay(.saturday, start: "18:00", end: "23:00", location: "토요일 장소")
        ])

        viewModel.input.didTapDayOfTheWeek.send(.thursday)

        let thursday = try XCTUnwrap(appearanceDay(.thursday, in: viewModel))
        XCTAssertEqual(thursday.openingHours.startTime, "11:00")
        XCTAssertEqual(thursday.openingHours.endTime, "15:00")
    }

    func test_TH1678_TC2_수정한시간이있으면_수정한시간을복사한다() throws {
        let viewModel = try makeViewModel(appearanceDays: [
            makeDay(.monday, start: "09:00", end: "12:00", location: "")
        ])

        viewModel.input.inputStartTime.send((day: .monday, time: "10:00"))
        viewModel.input.inputEndTime.send((day: .monday, time: "13:30"))
        viewModel.input.didTapDayOfTheWeek.send(.tuesday)

        let tuesday = try XCTUnwrap(appearanceDay(.tuesday, in: viewModel))
        XCTAssertEqual(tuesday.openingHours.startTime, "10:00")
        XCTAssertEqual(tuesday.openingHours.endTime, "13:30")
    }

    func test_TH1678_TC2_앞요일이없으면_가장가까운뒤요일의시간을복사한다() throws {
        let viewModel = try makeViewModel(appearanceDays: [
            makeDay(.thursday, start: "10:00", end: "14:00", location: ""),
            makeDay(.sunday, start: "16:00", end: "20:00", location: "")
        ])

        viewModel.input.didTapDayOfTheWeek.send(.monday)

        let monday = try XCTUnwrap(appearanceDay(.monday, in: viewModel))
        XCTAssertEqual(monday.openingHours.startTime, "10:00")
        XCTAssertEqual(monday.openingHours.endTime, "14:00")
    }

    func test_TH1678_TC2_시간을복사해도_출몰지역은복사하지않는다() throws {
        let viewModel = try makeViewModel(appearanceDays: [
            makeDay(.monday, start: "09:00", end: "12:00", location: "역삼역 3번 출구")
        ])

        viewModel.input.didTapDayOfTheWeek.send(.tuesday)

        let tuesday = try XCTUnwrap(appearanceDay(.tuesday, in: viewModel))
        XCTAssertEqual(tuesday.locationDescription, "")
    }

    func test_TH1678_TC3_금월수순서로켜도_요일은월수금순서다() throws {
        let viewModel = try makeViewModel(appearanceDays: [])

        viewModel.input.didTapDayOfTheWeek.send(.friday)
        viewModel.input.didTapDayOfTheWeek.send(.monday)
        viewModel.input.didTapDayOfTheWeek.send(.wednesday)

        XCTAssertEqual(viewModel.output.store.value.appearanceDays.map(\.dayOfTheWeek), [.monday, .wednesday, .friday])
    }

    func test_TH1678_TC3_저장하면_월요일부터일요일순서로요청한다() async throws {
        let repository = MockStoreRepository()
        repository.editStoreResult = .success("OK")
        let viewModel = try makeViewModel(appearanceDays: [], repository: repository)
        let popExpectation = expectation(description: "pop")
        viewModel.output.route
            .sink { route in
                if case .pop = route { popExpectation.fulfill() }
            }
            .store(in: &cancellables)

        viewModel.input.didTapDayOfTheWeek.send(.sunday)
        viewModel.input.didTapDayOfTheWeek.send(.tuesday)
        viewModel.input.didTapSaveButton.send(())

        await fulfillment(of: [popExpectation], timeout: 1)
        let request = try XCTUnwrap(repository.editStoreRequests.first)
        XCTAssertEqual(request.appearanceDays?.map(\.dayOfTheWeek), [.tuesday, .sunday])
    }

    func test_TH1678_TC4_서버에서받은요일이섞여있어도_화면진입시월요일부터정렬된다() throws {
        let store = try FixtureLoader.decode(BossStoreResponse.self, from: "BossStoreResponse")

        let viewModel = EditScheduleViewModel(config: .init(store: store), dependency: .init(storeRepository: MockStoreRepository(), logManager: MockLogManager()))

        XCTAssertEqual(store.appearanceDays.map(\.dayOfTheWeek), [.friday, .monday])
        XCTAssertEqual(viewModel.output.store.value.appearanceDays.map(\.dayOfTheWeek), [.monday, .friday])
    }

    private func makeViewModel(
        appearanceDays: [BossStoreAppearanceDayResponse],
        now: Date = Date(),
        repository: MockStoreRepository = MockStoreRepository()
    ) throws -> EditScheduleViewModel {
        var store = try FixtureLoader.decode(BossStoreResponse.self, from: "BossStoreResponse")
        store.appearanceDays = appearanceDays
        return EditScheduleViewModel(
            config: .init(store: store),
            dependency: .init(storeRepository: repository, logManager: MockLogManager(), now: { now })
        )
    }

    private func makeDay(_ day: DayOfTheWeek, start: String, end: String, location: String) -> BossStoreAppearanceDayResponse {
        BossStoreAppearanceDayResponse(
            dayOfTheWeek: day,
            locationDescription: location,
            openingHours: OperatingHours(endTime: end, startTime: start),
            isClosedDay: false
        )
    }

    private func appearanceDay(_ day: DayOfTheWeek, in viewModel: EditScheduleViewModel) -> BossStoreAppearanceDayResponse? {
        viewModel.output.store.value.appearanceDays.first { $0.dayOfTheWeek == day }
    }

    private func makeDate(hour: Int, minute: Int) -> Date {
        let components = DateComponents(year: 2026, month: 12, day: 5, hour: hour, minute: minute)
        return Calendar.current.date(from: components) ?? Date()
    }
}
