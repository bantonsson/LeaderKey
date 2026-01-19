import Combine
import Defaults
import XCTest

@testable import Leader_Key

// Note: fakeEvent helper is defined in KeyboardLayoutTests.swift
// and is accessible from this file since they're in the same test target

class AutoStickyTests: XCTestCase {
  var controller: Controller!
  var cancellables: Set<AnyCancellable>!
  var userState: UserState!
  var userConfig: UserConfig!
  var originalModifierKeyConfiguration: ModifierKeyConfig!

  override func setUp() {
    super.setUp()

    originalModifierKeyConfiguration = Defaults[.modifierKeyConfiguration]

    cancellables = Set<AnyCancellable>()

    // Create test instances
    userConfig = UserConfig()
    userState = UserState(userConfig: userConfig)
    controller = Controller(userState: userState, userConfig: userConfig)
  }

  override func tearDown() {
    Defaults[.modifierKeyConfiguration] = originalModifierKeyConfiguration
    cancellables = nil
    controller = nil
    userState = nil
    userConfig = nil
    super.tearDown()
  }

  // MARK: - Initial State Tests

  func testAutoStickyModeDefaultsToFalse() {
    XCTAssertFalse(
      userState.isInAutoStickyMode, "Auto-sticky mode should default to false")
  }

  func testGroupAutoStickyDefaultsToNil() {
    let group = Group(key: "g", actions: [])
    XCTAssertNil(group.autoSticky, "Group autoSticky should default to nil")
  }

  // MARK: - Group Navigation Tests

  func testNavigatingToGroupWithAutoStickyEnablesMode() {
    let group = Group(key: "g", label: "Test Group", autoSticky: true, actions: [])

    // Navigate to the group - this should automatically enable auto-sticky mode
    userState.display = group.key
    userState.navigateToGroup(group)

    XCTAssertTrue(
      userState.isInAutoStickyMode,
      "Auto-sticky mode should be enabled when navigating to group with autoSticky=true"
    )
  }

  func testNavigatingToGroupWithoutAutoStickyDoesNotEnableMode() {
    let group = Group(key: "g", label: "Test Group", actions: [])

    // Navigate to the group - this should not enable auto-sticky mode
    userState.display = group.key
    userState.navigateToGroup(group)

    XCTAssertFalse(
      userState.isInAutoStickyMode,
      "Auto-sticky mode should not be enabled when navigating to group without autoSticky"
    )
  }

  func testNavigatingToGroupWithAutoStickyFalseDoesNotEnableMode() {
    let group = Group(key: "g", label: "Test Group", autoSticky: false, actions: [])

    // Navigate to the group - this should not enable auto-sticky mode
    userState.display = group.key
    userState.navigateToGroup(group)

    XCTAssertFalse(
      userState.isInAutoStickyMode,
      "Auto-sticky mode should not be enabled when navigating to group with autoSticky=false"
    )
  }

  func testNavigatingFromAutoStickyToNonAutoStickyGroupDisablesMode() {
    // First navigate to an auto-sticky group
    let autoStickyGroup = Group(key: "a", label: "Auto Sticky", autoSticky: true, actions: [])
    userState.navigateToGroup(autoStickyGroup)
    XCTAssertTrue(userState.isInAutoStickyMode, "Should be in auto-sticky mode")

    // Then navigate to a non-auto-sticky group
    let normalGroup = Group(key: "n", label: "Normal", actions: [])
    userState.navigateToGroup(normalGroup)

    XCTAssertFalse(
      userState.isInAutoStickyMode,
      "Auto-sticky mode should be disabled when navigating to a non-auto-sticky group"
    )
  }

  // MARK: - Modifier Flag Change Tests

  func testModifierReleaseExitsAutoStickyModeWithControlGroupConfig() {
    Defaults[.modifierKeyConfiguration] = .controlGroupOptionSticky
    userState.isInAutoStickyMode = true

    // Create event with Option key released (no modifiers)
    let event = fakeEvent(
      keyCode: 0, characters: "", charactersIgnoringModifiers: "",
      modifierFlags: []
    )

    controller.handleModifierFlagsChanged(event)

    XCTAssertFalse(
      userState.isInAutoStickyMode,
      "Auto-sticky mode should exit when Option key is released with controlGroupOptionSticky config"
    )
  }

  func testModifierReleaseExitsAutoStickyModeWithOptionGroupConfig() {
    Defaults[.modifierKeyConfiguration] = .optionGroupControlSticky
    userState.isInAutoStickyMode = true

    // Create event with Control key released (no modifiers)
    let event = fakeEvent(
      keyCode: 0, characters: "", charactersIgnoringModifiers: "",
      modifierFlags: []
    )

    controller.handleModifierFlagsChanged(event)

    XCTAssertFalse(
      userState.isInAutoStickyMode,
      "Auto-sticky mode should exit when Control key is released with optionGroupControlSticky config"
    )
  }

  func testModifierHeldDoesNotExitAutoStickyModeWithControlGroupConfig() {
    Defaults[.modifierKeyConfiguration] = .controlGroupOptionSticky
    userState.isInAutoStickyMode = true

    // Create event with Option key still held
    let event = fakeEvent(
      keyCode: 0, characters: "", charactersIgnoringModifiers: "",
      modifierFlags: .option
    )

    controller.handleModifierFlagsChanged(event)

    XCTAssertTrue(
      userState.isInAutoStickyMode,
      "Auto-sticky mode should remain active when Option key is still held with controlGroupOptionSticky config"
    )
  }

  func testModifierHeldDoesNotExitAutoStickyModeWithOptionGroupConfig() {
    Defaults[.modifierKeyConfiguration] = .optionGroupControlSticky
    userState.isInAutoStickyMode = true

    // Create event with Control key still held
    let event = fakeEvent(
      keyCode: 0, characters: "", charactersIgnoringModifiers: "",
      modifierFlags: .control
    )

    controller.handleModifierFlagsChanged(event)

    XCTAssertTrue(
      userState.isInAutoStickyMode,
      "Auto-sticky mode should remain active when Control key is still held with optionGroupControlSticky config"
    )
  }

  func testModifierFlagsChangedWhenNotInAutoStickyModeDoesNothing() {
    Defaults[.modifierKeyConfiguration] = .controlGroupOptionSticky
    userState.isInAutoStickyMode = false

    // Create event with no modifiers
    let event = fakeEvent(
      keyCode: 0, characters: "", charactersIgnoringModifiers: "",
      modifierFlags: []
    )

    controller.handleModifierFlagsChanged(event)

    XCTAssertFalse(
      userState.isInAutoStickyMode,
      "Auto-sticky mode should remain false when not already active"
    )
  }

  // MARK: - State Clear Tests

  func testClearResetsAutoStickyMode() {
    userState.isInAutoStickyMode = true

    userState.clear()

    XCTAssertFalse(
      userState.isInAutoStickyMode,
      "Auto-sticky mode should be reset when clearing user state"
    )
  }

  // MARK: - JSON Encoding/Decoding Tests

  func testGroupWithAutoStickyEncodesToJSON() throws {
    let group = Group(
      key: "g", label: "Test Group", autoSticky: true,
      actions: [
        .action(Action(key: "a", type: .command, value: "test"))
      ])

    let encoder = JSONEncoder()
    let data = try encoder.encode(group)
    let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]

    XCTAssertNotNil(json?["autoSticky"], "autoSticky should be encoded to JSON")
    XCTAssertEqual(
      json?["autoSticky"] as? Bool, true, "autoSticky should be encoded as true")
  }

  func testGroupWithoutAutoStickyDoesNotIncludeInJSON() throws {
    let group = Group(
      key: "g", label: "Test Group",
      actions: [
        .action(Action(key: "a", type: .command, value: "test"))
      ])

    let encoder = JSONEncoder()
    let data = try encoder.encode(group)
    let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]

    XCTAssertNil(json?["autoSticky"], "autoSticky should not be included when nil")
  }

  func testGroupDecodesAutoStickyFromJSON() throws {
    let jsonString = """
      {
        "key": "g",
        "type": "group",
        "label": "Test Group",
        "autoSticky": true,
        "actions": []
      }
      """

    let data = jsonString.data(using: .utf8)!
    let decoder = JSONDecoder()
    let group = try decoder.decode(Group.self, from: data)

    XCTAssertEqual(
      group.autoSticky, true, "autoSticky should be decoded from JSON as true")
  }

  func testGroupDecodesWithoutAutoSticky() throws {
    let jsonString = """
      {
        "key": "g",
        "type": "group",
        "label": "Test Group",
        "actions": []
      }
      """

    let data = jsonString.data(using: .utf8)!
    let decoder = JSONDecoder()
    let group = try decoder.decode(Group.self, from: data)

    XCTAssertNil(group.autoSticky, "autoSticky should be nil when not in JSON")
  }

  func testActionOrGroupEncodesAndDecodesAutoSticky() throws {
    // Create a group with autoSticky enabled
    let originalGroup = Group(
      key: "t", label: "Test", autoSticky: true,
      actions: [
        .action(Action(key: "a", type: .command, value: "test"))
      ])
    let originalActionOrGroup = ActionOrGroup.group(originalGroup)

    // Encode to JSON
    let encoder = JSONEncoder()
    let data = try encoder.encode(originalActionOrGroup)

    // Decode from JSON
    let decoder = JSONDecoder()
    let decodedActionOrGroup = try decoder.decode(ActionOrGroup.self, from: data)

    // Verify autoSticky is preserved
    guard case .group(let decodedGroup) = decodedActionOrGroup else {
      XCTFail("Expected group, got action")
      return
    }

    XCTAssertEqual(
      decodedGroup.autoSticky, true,
      "autoSticky should be preserved through encode/decode cycle")
  }

  // MARK: - Equality Tests

  func testGroupEqualityWithAutoSticky() {
    let group1 = Group(key: "g", label: "Test", autoSticky: true, actions: [])
    let group2 = Group(key: "g", label: "Test", autoSticky: true, actions: [])

    XCTAssertEqual(group1, group2, "Groups with same autoSticky should be equal")
  }

  func testGroupInequalityWithDifferentAutoSticky() {
    let group1 = Group(key: "g", label: "Test", autoSticky: true, actions: [])
    let group2 = Group(key: "g", label: "Test", autoSticky: false, actions: [])

    XCTAssertNotEqual(
      group1, group2, "Groups with different autoSticky values should not be equal")
  }

  func testGroupInequalityWithOneAutoStickyNil() {
    let group1 = Group(key: "g", label: "Test", autoSticky: true, actions: [])
    let group2 = Group(key: "g", label: "Test", actions: [])

    XCTAssertNotEqual(
      group1, group2, "Groups with different autoSticky (one nil) should not be equal")
  }
}
