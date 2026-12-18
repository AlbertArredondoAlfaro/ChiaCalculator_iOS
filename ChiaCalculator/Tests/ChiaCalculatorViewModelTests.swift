import XCTest
@testable import ChiaCalculator

final class ChiaCalculatorViewModelTests: XCTestCase {
    func testPlotSizeTableK32C0() {
        let size = PlotSizeTable.sizeGiB(for: .k32, compression: .c0)
        XCTAssertEqual(size, 101.4, accuracy: 0.01)
    }

    func testPlotSizeTableK32C5() {
        let size = PlotSizeTable.sizeGiB(for: .k32, compression: .c5)
        XCTAssertEqual(size, 81.3, accuracy: 0.01)
    }

    func testBlockRewardBeforeFirstHalving() {
        let reward = ChiaCalculatorViewModel.rewardForHeight(1_000_000)
        XCTAssertEqual(reward, 2.0, accuracy: 0.0001)
    }

    func testBlockRewardAfterFirstHalving() {
        let reward = ChiaCalculatorViewModel.rewardForHeight(6_000_000)
        XCTAssertEqual(reward, 1.0, accuracy: 0.0001)
    }

    func testPlotCountToBytesUsesSelectedSize() {
        let model = ChiaCalculatorViewModel()
        model.selectedKSize = .k32
        model.selectedCompression = .c5
        model.plotCount = 10
        let expectedGiB = 81.3 * 10
        let expectedBytes = expectedGiB * pow(1024.0, 3.0)
        XCTAssertEqual(model.ownedSpaceBytes, expectedBytes, accuracy: 1.0)
    }

    func testAdaptiveColumnsFollowAvailableWidthAndTextSize() {
        XCTAssertFalse(AdaptiveLayoutPolicy.usesColumns(availableWidth: 390, accessibilityTextSize: false))
        XCTAssertFalse(AdaptiveLayoutPolicy.usesColumns(availableWidth: 599, accessibilityTextSize: false))
        XCTAssertTrue(AdaptiveLayoutPolicy.usesColumns(availableWidth: 600, accessibilityTextSize: false))
        XCTAssertTrue(AdaptiveLayoutPolicy.usesColumns(availableWidth: 1024, accessibilityTextSize: false))
        XCTAssertFalse(AdaptiveLayoutPolicy.usesColumns(availableWidth: 1024, accessibilityTextSize: true))
    }

    func testControlsStackOnlyForNarrowOrAccessibleLayouts() {
        XCTAssertTrue(AdaptiveLayoutPolicy.stacksControls(availableWidth: 320, accessibilityTextSize: false))
        XCTAssertTrue(AdaptiveLayoutPolicy.stacksControls(availableWidth: 339, accessibilityTextSize: false))
        XCTAssertFalse(AdaptiveLayoutPolicy.stacksControls(availableWidth: 340, accessibilityTextSize: false))
        XCTAssertFalse(AdaptiveLayoutPolicy.stacksControls(availableWidth: 353, accessibilityTextSize: false))
        XCTAssertFalse(AdaptiveLayoutPolicy.stacksControls(availableWidth: 360, accessibilityTextSize: false))
        XCTAssertTrue(AdaptiveLayoutPolicy.stacksControls(availableWidth: 600, accessibilityTextSize: true))
    }

    func testPlotSliderScaleCoversTheFullPlotCountRange() {
        let maximumPlots = 10_000_000
        XCTAssertEqual(PlotSliderScale.plots(for: 0, maximumPlots: maximumPlots), 1)
        XCTAssertEqual(PlotSliderScale.plots(for: 1, maximumPlots: maximumPlots), maximumPlots)
        XCTAssertEqual(PlotSliderScale.position(for: maximumPlots, maximumPlots: maximumPlots), 1)
        XCTAssertGreaterThan(PlotSliderScale.plots(for: 0.99, maximumPlots: maximumPlots), 200_000)
    }
}
