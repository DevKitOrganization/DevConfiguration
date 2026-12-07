//
//  ConfigVariableListViewModeling.swift
//  DevConfiguration
//
//  Created by Prachi Gauriar on 3/9/2026.
//

#if os(iOS)

import Configuration
import Foundation

/// The interface for a configuration variable list view's view model.
///
/// `ConfigVariableListViewModeling` defines the minimal interface that ``ConfigVariableListView`` needs to display and
/// manage the list of configuration variables. The view binds to properties and calls methods on this protocol without
/// knowing the concrete implementation.
@MainActor
protocol ConfigVariableListViewModeling: Observable {
    /// The associated detail view model type.
    associatedtype DetailViewModel: ConfigVariableDetailViewModeling

    /// The current search text for filtering variables.
    var searchText: String { get set }

    /// Whether the list shows the editor’s custom content.
    ///
    /// The custom content is hidden while the search text is non-empty, so search results show only matching
    /// variables.
    var showsCustomContent: Bool { get }

    /// Whether the list is filtered to show only variables with overrides.
    var showOverridesOnly: Bool { get set }

    /// Whether any variable in the document has an active override.
    var hasAnyOverrides: Bool { get }

    /// The number of variables currently visible in the list, reflecting the search text and override filter.
    var visibleVariableCount: Int { get }

    /// The total number of registered variables, regardless of the search text or override filter.
    var totalVariableCount: Int { get }

    /// The filtered, sorted, and titled sections of variables to display.
    ///
    /// `variableSections` reflects the current search text and override filter. Each section's title is already
    /// resolved for display, so the view can render the sections directly.
    var variableSections: [VariableSection] { get }

    /// Whether the working copy has unsaved changes.
    var isDirty: Bool { get }

    /// Whether the undo manager can undo.
    var canUndo: Bool { get }

    /// Whether the undo manager can redo.
    var canRedo: Bool { get }

    /// Whether the save confirmation alert is showing.
    var isShowingSaveAlert: Bool { get set }

    /// Whether the clear overrides confirmation alert is showing.
    var isShowingClearAlert: Bool { get set }

    /// Requests dismissal of the editor.
    ///
    /// If the working copy has unsaved changes, this presents the save alert. Otherwise, it dismisses without saving.
    ///
    /// - Parameter dismiss: A closure that dismisses the editor view using the environment's dismiss action.
    func requestDismiss(_ dismiss: () -> Void)

    /// Saves the working copy and dismisses the editor.
    ///
    /// This saves the document and calls the consumer's dismiss closure with the changed variables. If no consumer
    /// dismiss closure was provided, it calls the provided `dismiss` closure instead.
    ///
    /// - Parameter dismiss: A closure that dismisses the editor view using the environment's dismiss action.
    func saveAndDismiss(_ dismiss: () -> Void)

    /// Dismisses the editor without saving.
    ///
    /// This calls the consumer's dismiss closure with an empty array. If no consumer dismiss closure was provided, it
    /// calls the provided `dismiss` closure instead.
    ///
    /// - Parameter dismiss: A closure that dismisses the editor view using the environment's dismiss action.
    func dismissWithoutSaving(_ dismiss: () -> Void)

    /// Requests clearing all overrides by presenting the clear confirmation alert.
    func requestClearAllOverrides()

    /// Confirms clearing all overrides from the working copy.
    func confirmClearAllOverrides()

    /// Undoes the last working copy change.
    func undo()

    /// Redoes the last undone working copy change.
    func redo()

    /// Creates a detail view model for the variable with the given key.
    ///
    /// - Parameter key: The configuration key of the variable to display.
    /// - Returns: A detail view model for the variable.
    func makeDetailViewModel(for key: ConfigKey) -> DetailViewModel
}

#endif
