//
//  ConfigVariableListViewModelTests.swift
//  DevConfiguration
//
//  Created by Prachi Gauriar on 3/9/2026.
//

#if os(iOS)
import Configuration
import DevTesting
import Foundation
import Testing

@testable import DevConfiguration

@MainActor
struct ConfigVariableListViewModelTests: RandomValueGenerating {
    var randomNumberGenerator = makeRandomNumberGenerator()

    let editorOverrideProvider: EditorOverrideProvider
    var workingCopyDisplayName: String!
    let undoManager = UndoManager()

    nonisolated(unsafe) var dismissStub = Stub<[RegisteredConfigVariable], Void>()


    init() {
        let userDefaults = UserDefaults(suiteName: "devkit.DevConfiguration.test.\(UUID())")!
        userDefaults.removeObject(forKey: "editorOverrides")
        editorOverrideProvider = EditorOverrideProvider(userDefaults: userDefaults)
        workingCopyDisplayName = randomAlphanumericString()
    }


    // MARK: - Helpers

    mutating func makeDocument(
        namedProviders: [NamedConfigProvider] = [],
        registeredVariables: [RegisteredConfigVariable]? = nil,
    ) -> EditorDocument {
        EditorDocument(
            editorOverrideProvider: editorOverrideProvider,
            workingCopyDisplayName: workingCopyDisplayName,
            namedProviders: namedProviders,
            registeredVariables: registeredVariables ?? [randomRegisteredVariable()],
            undoManager: undoManager,
        )
    }


    func makeViewModel(document: EditorDocument) -> ConfigVariableListViewModel {
        ConfigVariableListViewModel(document: document, dismiss: { self.dismissStub($0) })
    }


    // MARK: - variableSections

    @Test
    mutating func variableSectionsMapsItemsFromDocument() {
        // set up with two registered variables that have display names
        var metadata1 = ConfigVariableMetadata()
        metadata1.displayName = "Alpha"
        let defaultContent1 = ConfigContent.string(randomAlphanumericString())
        let variable1 = randomRegisteredVariable(defaultContent: defaultContent1, metadata: metadata1)

        var metadata2 = ConfigVariableMetadata()
        metadata2.displayName = "Beta"
        let defaultContent2 = ConfigContent.int(randomInt(in: .min ... .max))
        let variable2 = randomRegisteredVariable(defaultContent: defaultContent2, metadata: metadata2)

        let document = makeDocument(registeredVariables: [variable1, variable2])
        let viewModel = makeViewModel(document: document)

        // exercise
        let items = viewModel.variableSections.flatMap(\.items)

        // expect items sorted by display name with correct fields
        let expected = [
            VariableListItem(
                key: variable1.key,
                displayName: "Alpha",
                currentValue: defaultContent1.displayString,
                providerName: localizedString("editor.defaultProviderName"),
                providerIndex: 0,
                isSecret: variable1.isSecret,
                hasOverride: false,
                group: nil,
                editorControl: variable1.editorControl,
            ),
            VariableListItem(
                key: variable2.key,
                displayName: "Beta",
                currentValue: defaultContent2.displayString,
                providerName: localizedString("editor.defaultProviderName"),
                providerIndex: 0,
                isSecret: variable2.isSecret,
                hasOverride: false,
                group: nil,
                editorControl: variable2.editorControl,
            ),
        ]
        #expect(items == expected)
    }


    @Test
    mutating func variableSectionsUsesKeyDescriptionWhenDisplayNameIsNil() {
        // set up with a variable that has no display name metadata
        let defaultContent = ConfigContent.string(randomAlphanumericString())
        let variable = randomRegisteredVariable(defaultContent: defaultContent)

        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        // exercise
        let items = viewModel.variableSections.flatMap(\.items)

        // expect the item uses the key's description as the display name
        let expected = [
            VariableListItem(
                key: variable.key,
                displayName: variable.key.description,
                currentValue: defaultContent.displayString,
                providerName: localizedString("editor.defaultProviderName"),
                providerIndex: 0,
                isSecret: variable.isSecret,
                hasOverride: false,
                group: nil,
                editorControl: variable.editorControl,
            )
        ]
        #expect(items == expected)
    }


    @Test
    mutating func variableSectionsFiltersByDisplayName() {
        // set up with two variables, one matching the search text
        var metadata1 = ConfigVariableMetadata()
        metadata1.displayName = "ServerURL"
        let variable1 = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadata1,
        )

        var metadata2 = ConfigVariableMetadata()
        metadata2.displayName = "Timeout"
        let variable2 = randomRegisteredVariable(
            defaultContent: .int(randomInt(in: .min ... .max)),
            metadata: metadata2,
        )

        let document = makeDocument(registeredVariables: [variable1, variable2])
        let viewModel = makeViewModel(document: document)
        viewModel.searchText = "Server"

        // exercise
        let items = viewModel.variableSections.flatMap(\.items)

        // expect only the matching variable is returned
        #expect(items.count == 1)
        #expect(items.first?.displayName == "ServerURL")
    }


    @Test
    mutating func variableSectionsFiltersByKeyDescription() {
        // set up with a variable whose display name doesn't match but key does
        var metadata = ConfigVariableMetadata()
        metadata.displayName = "Something Else"
        let key = ConfigKey(["server", "url"])
        let variable = randomRegisteredVariable(
            key: key,
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadata,
        )

        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)
        viewModel.searchText = "server"

        // exercise
        let items = viewModel.variableSections.flatMap(\.items)

        // expect the variable is returned because the key matches
        #expect(items.count == 1)
        #expect(items.first?.key == key)
    }


    @Test
    mutating func variableSectionsReturnsAllWhenSearchTextIsEmpty() {
        // set up with two variables and empty search text
        let variable1 = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let variable2 = randomRegisteredVariable(defaultContent: .int(randomInt(in: .min ... .max)))

        let document = makeDocument(registeredVariables: [variable1, variable2])
        let viewModel = makeViewModel(document: document)

        // exercise
        let items = viewModel.variableSections.flatMap(\.items)

        // expect all variables are returned
        #expect(items.count == 2)
    }


    @Test
    mutating func variableSectionsSortsItemsByDisplayName() {
        // set up with variables whose display names sort in a specific order
        var metadataC = ConfigVariableMetadata()
        metadataC.displayName = "Charlie"
        let variableC = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadataC,
        )

        var metadataA = ConfigVariableMetadata()
        metadataA.displayName = "Alpha"
        let variableA = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadataA,
        )

        var metadataB = ConfigVariableMetadata()
        metadataB.displayName = "Bravo"
        let variableB = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadataB,
        )

        // register in non-sorted order
        let document = makeDocument(registeredVariables: [variableC, variableA, variableB])
        let viewModel = makeViewModel(document: document)

        // exercise
        let items = viewModel.variableSections.flatMap(\.items)

        // expect items are sorted by display name
        let displayNames = items.map(\.displayName)
        #expect(displayNames == ["Alpha", "Bravo", "Charlie"])
    }


    @Test
    mutating func variableSectionsFiltersToOverridesOnly() {
        // set up with two variables, one with an override
        var metadata1 = ConfigVariableMetadata()
        metadata1.displayName = "Alpha"
        let variable1 = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadata1,
        )

        var metadata2 = ConfigVariableMetadata()
        metadata2.displayName = "Beta"
        let variable2 = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadata2,
        )

        let document = makeDocument(registeredVariables: [variable1, variable2])
        document.setOverride(.string(randomAlphanumericString()), forKey: variable1.key)

        let viewModel = makeViewModel(document: document)
        viewModel.showOverridesOnly = true

        // exercise
        let items = viewModel.variableSections.flatMap(\.items)

        // expect only the overridden variable is returned
        #expect(items.count == 1)
        #expect(items.first?.key == variable1.key)
    }


    @Test
    mutating func variableSectionsReturnsAllWhenShowOverridesOnlyIsFalse() {
        // set up with two variables, one with an override
        let variable1 = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let variable2 = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))

        let document = makeDocument(registeredVariables: [variable1, variable2])
        document.setOverride(.string(randomAlphanumericString()), forKey: variable1.key)

        let viewModel = makeViewModel(document: document)

        // exercise
        let items = viewModel.variableSections.flatMap(\.items)

        // expect both variables are returned
        #expect(items.count == 2)
    }


    @Test
    mutating func variableSectionsRespectsOverrideFilterWithinGroups() {
        // set up with two variables in the same group, one with an override
        let group = ConfigVariableGroup("Settings")

        var metadata1 = ConfigVariableMetadata()
        metadata1.displayName = "Alpha"
        metadata1.group = group
        let variable1 = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadata1,
        )

        var metadata2 = ConfigVariableMetadata()
        metadata2.displayName = "Beta"
        metadata2.group = group
        let variable2 = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadata2,
        )

        let document = makeDocument(registeredVariables: [variable1, variable2])
        document.setOverride(.string(randomAlphanumericString()), forKey: variable1.key)

        let viewModel = makeViewModel(document: document)
        viewModel.showOverridesOnly = true

        // exercise
        let sections = viewModel.variableSections

        // expect the group's section still appears but only contains the overridden variable
        #expect(sections.count == 1)
        #expect(sections[0].title == group.rawValue)
        #expect(sections[0].items.count == 1)
        #expect(sections[0].items[0].key == variable1.key)
    }


    @Test
    mutating func variableSectionsSortsGroupsAlphabetically() {
        // set up with variables in different groups
        var metadataB = ConfigVariableMetadata()
        metadataB.displayName = "Var B"
        metadataB.group = ConfigVariableGroup("Networking")
        let variableB = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadataB,
        )

        var metadataA = ConfigVariableMetadata()
        metadataA.displayName = "Var A"
        metadataA.group = ConfigVariableGroup("Auth")
        let variableA = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadataA,
        )

        let document = makeDocument(registeredVariables: [variableB, variableA])
        let viewModel = makeViewModel(document: document)

        // exercise
        let sections = viewModel.variableSections

        // expect group sections sorted alphabetically by title
        #expect(sections.map(\.title) == ["Auth", "Networking"])
    }


    @Test
    mutating func variableSectionsSeparatesUngroupedVariablesIntoOwnSection() {
        // set up with one grouped and one ungrouped variable
        var metadataGrouped = ConfigVariableMetadata()
        metadataGrouped.displayName = "Grouped Var"
        metadataGrouped.group = ConfigVariableGroup("Alpha")
        let groupedVariable = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadataGrouped,
        )

        var metadataUngrouped = ConfigVariableMetadata()
        metadataUngrouped.displayName = "Ungrouped Var"
        let ungroupedVariable = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadataUngrouped,
        )

        let document = makeDocument(registeredVariables: [ungroupedVariable, groupedVariable])
        let viewModel = makeViewModel(document: document)

        // exercise
        let sections = viewModel.variableSections

        // expect the ungrouped variable to be in its own section, titled for the "other" case since a group exists
        #expect(sections.count == 2)
        #expect(sections[0].title == "Alpha")
        #expect(sections[0].items.count == 1)
        #expect(sections[1].title == localizedString("editorView.remainderSection.header"))
        #expect(sections[1].items.count == 1)
    }


    @Test
    mutating func variableSectionsUsesVariablesTitleWhenThereAreNoGroups() {
        // set up with only ungrouped variables
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        // exercise
        let sections = viewModel.variableSections

        // expect a single section titled for the "no groups" case
        #expect(sections.count == 1)
        #expect(sections[0].title == localizedString("editorView.variablesSection.header"))
        #expect(sections[0].items.count == 1)
    }


    @Test
    mutating func variableSectionsSortsItemsWithinGroups() {
        // set up with two variables in the same group, unsorted
        let group = ConfigVariableGroup("Features")

        var metadataZ = ConfigVariableMetadata()
        metadataZ.displayName = "Zebra"
        metadataZ.group = group
        let variableZ = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadataZ,
        )

        var metadataA = ConfigVariableMetadata()
        metadataA.displayName = "Apple"
        metadataA.group = group
        let variableA = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadataA,
        )

        let document = makeDocument(registeredVariables: [variableZ, variableA])
        let viewModel = makeViewModel(document: document)

        // exercise
        let sections = viewModel.variableSections

        // expect items sorted by display name within the group
        #expect(sections.count == 1)
        let displayNames = sections[0].items.map(\.displayName)
        #expect(displayNames == ["Apple", "Zebra"])
    }


    @Test
    mutating func variableSectionsRespectsSearchFilterWithinGroups() {
        // set up with two variables in a group, only one matching search
        let group = ConfigVariableGroup("Settings")

        var metadata1 = ConfigVariableMetadata()
        metadata1.displayName = "ServerURL"
        metadata1.group = group
        let variable1 = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadata1,
        )

        var metadata2 = ConfigVariableMetadata()
        metadata2.displayName = "Timeout"
        metadata2.group = group
        let variable2 = randomRegisteredVariable(
            defaultContent: .string(randomAlphanumericString()),
            metadata: metadata2,
        )

        let document = makeDocument(registeredVariables: [variable1, variable2])
        let viewModel = makeViewModel(document: document)
        viewModel.searchText = "Server"

        // exercise
        let sections = viewModel.variableSections

        // expect only the matching variable appears
        #expect(sections.count == 1)
        #expect(sections[0].items.count == 1)
        #expect(sections[0].items[0].displayName == "ServerURL")
    }


    // MARK: - hasAnyOverrides

    @Test
    mutating func hasAnyOverridesReturnsFalseWhenNoOverrides() {
        // set up
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        // exercise & expect
        #expect(!viewModel.hasAnyOverrides)
    }


    @Test
    mutating func hasAnyOverridesReturnsTrueWhenOverrideExists() {
        // set up
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        document.setOverride(.string(randomAlphanumericString()), forKey: variable.key)

        // exercise & expect
        #expect(viewModel.hasAnyOverrides)
    }


    // MARK: - visibleVariableCount

    @Test
    mutating func visibleVariableCountReflectsCurrentFilters() {
        // set up with two variables, one with an override
        let variable1 = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let variable2 = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))

        let document = makeDocument(registeredVariables: [variable1, variable2])
        document.setOverride(.string(randomAlphanumericString()), forKey: variable1.key)

        let viewModel = makeViewModel(document: document)

        // expect both variables are visible before filtering
        #expect(viewModel.visibleVariableCount == 2)

        // exercise by enabling the overrides-only filter
        viewModel.showOverridesOnly = true

        // expect only the overridden variable is visible
        #expect(viewModel.visibleVariableCount == 1)
    }


    // MARK: - showsCustomContent

    @Test
    mutating func showsCustomContentIsTrueWhenSearchTextIsEmpty() {
        // set up with empty search text
        let document = makeDocument()
        let viewModel = makeViewModel(document: document)

        // exercise & expect the custom content is shown
        #expect(viewModel.showsCustomContent)
    }


    @Test
    mutating func showsCustomContentIsFalseWhenSearchTextIsNotEmpty() {
        // set up with non-empty search text
        let document = makeDocument()
        let viewModel = makeViewModel(document: document)
        viewModel.searchText = randomAlphanumericString()

        // exercise & expect the custom content is hidden
        #expect(!viewModel.showsCustomContent)
    }


    // MARK: - totalVariableCount

    @Test
    mutating func totalVariableCountIgnoresFilters() {
        // set up with two variables, one with an override
        let variable1 = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let variable2 = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))

        let document = makeDocument(registeredVariables: [variable1, variable2])
        document.setOverride(.string(randomAlphanumericString()), forKey: variable1.key)

        let viewModel = makeViewModel(document: document)
        viewModel.showOverridesOnly = true
        viewModel.searchText = "nonexistent search text"

        // exercise & expect the total ignores both the search text and override filter
        #expect(viewModel.totalVariableCount == 2)
    }


    // MARK: - isDirty

    @Test
    mutating func isDirtyDelegatesToDocument() {
        // set up
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        // expect clean initially
        #expect(!viewModel.isDirty)

        // exercise by adding an override
        document.setOverride(.string(randomAlphanumericString()), forKey: variable.key)

        // expect dirty
        #expect(viewModel.isDirty)
    }


    // MARK: - canUndo

    @Test
    mutating func canUndoDelegatesToUndoManager() {
        // set up
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        // expect can't undo initially
        #expect(!viewModel.canUndo)

        // exercise by adding an override
        document.setOverride(.string(randomAlphanumericString()), forKey: variable.key)

        // expect can undo
        #expect(viewModel.canUndo)
    }


    // MARK: - canRedo

    @Test
    mutating func canRedoDelegatesToUndoManager() {
        // set up with an override then undo
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        document.setOverride(.string(randomAlphanumericString()), forKey: variable.key)
        undoManager.undo()

        // exercise
        let canRedo = viewModel.canRedo

        // expect can redo after undo
        #expect(canRedo)
    }


    // MARK: - requestDismiss

    @Test
    mutating func requestDismissCallsDismissClosureWhenClean() {
        // set up with no overrides
        let document = makeDocument()
        let viewModel = makeViewModel(document: document)

        // exercise
        viewModel.requestDismiss {}

        // expect the dismiss closure was called with an empty array and save alert is not showing
        #expect(dismissStub.callArguments.map { $0.map(\.key) } == [[]])
        #expect(!viewModel.isShowingSaveAlert)
    }


    @Test
    mutating func requestDismissCallsFallbackWhenCleanAndNoDismissClosure() async {
        // set up with no overrides and no dismiss closure
        let document = makeDocument()
        let viewModel = ConfigVariableListViewModel(document: document, dismiss: nil)

        // exercise
        await confirmation { fallbackDismissed in
            viewModel.requestDismiss { fallbackDismissed() }
        }

        // expect save alert is not showing
        #expect(!viewModel.isShowingSaveAlert)
    }


    @Test
    mutating func requestDismissShowsSaveAlertWhenDirty() {
        // set up with an override to make the document dirty
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        document.setOverride(.string(randomAlphanumericString()), forKey: variable.key)

        // exercise
        viewModel.requestDismiss {}

        // expect save alert is showing and dismiss was not called
        #expect(viewModel.isShowingSaveAlert)
    }


    // MARK: - saveAndDismiss

    @Test
    mutating func saveAndDismissCallsDismissClosureWithChangedVariables() async throws {
        // set up with an override
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        document.setOverride(.string(randomAlphanumericString()), forKey: variable.key)

        // exercise
        viewModel.saveAndDismiss {}

        // expect dismiss closure was called with the changed variable and document is no longer dirty
        let dismissedVariables = try #require(dismissStub.callArguments.first)
        #expect(dismissedVariables.map(\.key) == [variable.key])
        #expect(!viewModel.isDirty)
    }


    @Test
    mutating func saveAndDismissCallsFallbackWhenNoDismissClosure() async {
        // set up with an override and no dismiss closure
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = ConfigVariableListViewModel(document: document, dismiss: nil)

        document.setOverride(.string(randomAlphanumericString()), forKey: variable.key)

        // exercise
        await confirmation { fallbackDismissed in
            viewModel.saveAndDismiss { fallbackDismissed() }
        }

        // expect document is no longer dirty
        #expect(!viewModel.isDirty)
    }


    // MARK: - dismissWithoutSaving

    @Test
    mutating func dismissWithoutSavingCallsDismissClosureWithEmptyArray() {
        // set up
        let document = makeDocument()
        let viewModel = makeViewModel(document: document)

        // exercise
        viewModel.dismissWithoutSaving {}

        // expect dismiss closure was called with an empty array
        #expect(dismissStub.callArguments.map { $0.map(\.key) } == [[]])
    }


    @Test
    mutating func dismissWithoutSavingCallsFallbackWhenNoDismissClosure() async {
        // set up with no dismiss closure
        let document = makeDocument()
        let viewModel = ConfigVariableListViewModel(document: document, dismiss: nil)

        // exercise
        await confirmation { fallbackDismissed in
            viewModel.dismissWithoutSaving { fallbackDismissed() }
        }
    }


    // MARK: - requestClearAllOverrides

    @Test
    mutating func requestClearAllOverridesShowsClearAlert() {
        // set up
        let document = makeDocument()
        let viewModel = makeViewModel(document: document)

        // exercise
        viewModel.requestClearAllOverrides()

        // expect clear alert is showing
        #expect(viewModel.isShowingClearAlert)
    }


    // MARK: - confirmClearAllOverrides

    @Test
    mutating func confirmClearAllOverridesDelegatesToDocument() {
        // set up with an override
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        document.setOverride(.string(randomAlphanumericString()), forKey: variable.key)

        // exercise
        viewModel.confirmClearAllOverrides()

        // expect working copy is empty
        #expect(document.workingCopy.isEmpty)
    }


    @Test
    mutating func confirmClearAllOverridesClearsShowOverridesOnly() {
        // set up with an override and the overrides-only filter engaged
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        document.setOverride(.string(randomAlphanumericString()), forKey: variable.key)
        viewModel.showOverridesOnly = true

        // exercise
        viewModel.confirmClearAllOverrides()

        // expect the filter is turned back off
        #expect(!viewModel.showOverridesOnly)
    }


    // MARK: - undo

    @Test
    mutating func undoDelegatesToUndoManager() {
        // set up with an override
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        document.setOverride(.string(randomAlphanumericString()), forKey: variable.key)

        // exercise
        viewModel.undo()

        // expect override is removed
        #expect(!document.hasOverride(forKey: variable.key))
    }


    // MARK: - redo

    @Test
    mutating func redoDelegatesToUndoManager() {
        // set up with an override then undo
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        let content = ConfigContent.string(randomAlphanumericString())
        document.setOverride(content, forKey: variable.key)
        undoManager.undo()

        // exercise
        viewModel.redo()

        // expect override is restored
        #expect(document.override(forKey: variable.key) == content)
    }


    // MARK: - makeDetailViewModel

    @Test
    mutating func makeDetailViewModelReturnsViewModelForKey() {
        // set up
        let variable = randomRegisteredVariable(defaultContent: .string(randomAlphanumericString()))
        let document = makeDocument(registeredVariables: [variable])
        let viewModel = makeViewModel(document: document)

        // exercise
        let detailViewModel = viewModel.makeDetailViewModel(for: variable.key)

        // expect the detail view model has the correct key
        #expect(detailViewModel.key == variable.key)
    }
}
#endif
