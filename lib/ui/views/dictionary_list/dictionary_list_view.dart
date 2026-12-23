import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:sagase_dictionary/sagase_dictionary.dart';
import 'package:sagase/ui/widgets/grammar_list_item.dart';
import 'package:sagase/ui/widgets/kanji_list_item.dart';
import 'package:sagase/ui/widgets/vocab_list_item.dart';
import 'package:stacked/stacked.dart';
import 'package:stacked_hooks/stacked_hooks.dart';

import 'dictionary_list_viewmodel.dart';

class DictionaryListView extends StackedView<DictionaryListViewModel> {
  final DictionaryList dictionaryList;

  const DictionaryListView(this.dictionaryList, {super.key});

  @override
  DictionaryListViewModel viewModelBuilder(BuildContext context) =>
      DictionaryListViewModel(dictionaryList);

  @override
  Widget builder(context, viewModel, child) {
    final tabs = <_DictionaryListTab>[];
    if (viewModel.loaded) {
      if (viewModel.vocabList!.isNotEmpty) tabs.add(_DictionaryListTab.vocab);
      if (viewModel.kanjiList!.isNotEmpty) tabs.add(_DictionaryListTab.kanji);
      if (viewModel.grammarList!.isNotEmpty) {
        tabs.add(_DictionaryListTab.grammar);
      }
    }

    return PopScope(
      canPop: !viewModel.searching ||
          Theme.of(context).platform == TargetPlatform.iOS,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) viewModel.stopSearch();
      },
      child: DefaultTabController(
        length: tabs.length,
        child: Scaffold(
          appBar: AppBar(
            title: viewModel.searching
                ? const _SearchTextField()
                : Text(viewModel.dictionaryList.name),
            actions: viewModel.searching
                ? [
                    IconButton(
                      tooltip: 'Close search',
                      onPressed: viewModel.stopSearch,
                      icon: const Icon(Icons.close),
                    ),
                  ]
                : [
                    if (tabs.isNotEmpty)
                      IconButton(
                        tooltip: 'Search list',
                        onPressed: viewModel.startSearch,
                        icon: const Icon(Icons.search),
                      ),
                    IconButton(
                      tooltip: 'Study flashcards',
                      onPressed: viewModel.studyFlashcards,
                      icon: const Icon(Icons.style),
                    ),
                    if (viewModel.dictionaryList is MyDictionaryList)
                      PopupMenuButton<PopupMenuItemType>(
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: PopupMenuItemType.rename,
                            child: Text('Rename'),
                          ),
                          const PopupMenuItem(
                            value: PopupMenuItemType.delete,
                            child: Text('Delete'),
                          ),
                          const PopupMenuItem(
                            value: PopupMenuItemType.share,
                            child: Text('Share'),
                          ),
                        ],
                        onSelected: viewModel.handlePopupMenuButton,
                      ),
                  ],
            bottom: tabs.length > 1
                ? TabBar(
                    tabs: tabs
                        .map((tab) => Tab(text: _tabLabel(tab, viewModel)))
                        .toList(growable: false),
                  )
                : null,
          ),
          body: SafeArea(
            bottom: false,
            child: !viewModel.loaded
                ? const Center(child: CircularProgressIndicator())
                : tabs.isEmpty
                    ? const _Empty()
                    : tabs.length == 1
                        ? _buildTabContent(tabs.first)
                        : TabBarView(
                            children: tabs
                                .map(_buildTabContent)
                                .toList(growable: false),
                          ),
          ),
        ),
      ),
    );
  }

  String _tabLabel(_DictionaryListTab tab, DictionaryListViewModel viewModel) {
    if (!viewModel.filterActive) return tab.label;
    final count = switch (tab) {
      _DictionaryListTab.vocab => viewModel.filteredVocabList.length,
      _DictionaryListTab.kanji => viewModel.filteredKanjiList.length,
      _DictionaryListTab.grammar => viewModel.filteredGrammarList.length,
    };
    return '${tab.label} ($count)';
  }

  Widget _buildTabContent(_DictionaryListTab tab) {
    switch (tab) {
      case _DictionaryListTab.vocab:
        return const _VocabList();
      case _DictionaryListTab.kanji:
        return const _KanjiList();
      case _DictionaryListTab.grammar:
        return const _GrammarList();
    }
  }
}

enum _DictionaryListTab {
  vocab('Vocab'),
  kanji('Kanji'),
  grammar('Grammar');

  final String label;
  const _DictionaryListTab(this.label);
}

class _VocabList extends ViewModelWidget<DictionaryListViewModel> {
  const _VocabList();

  @override
  Widget build(BuildContext context, DictionaryListViewModel viewModel) {
    if (viewModel.filteredVocabList.isEmpty) return const _NoMatches();

    return ListView.separated(
      key: ValueKey(viewModel.searchText),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      separatorBuilder: (_, __) => const Divider(
        height: 1,
        indent: 8,
        endIndent: 8,
      ),
      itemCount: viewModel.filteredVocabList.length,
      itemBuilder: (context, index) {
        final current = viewModel.filteredVocabList[index];

        return VocabListItem(
          vocab: current,
          onPressed: () => viewModel.navigateToVocab(current, index),
        );
      },
    );
  }
}

class _KanjiList extends ViewModelWidget<DictionaryListViewModel> {
  const _KanjiList();

  @override
  Widget build(BuildContext context, DictionaryListViewModel viewModel) {
    if (viewModel.filteredKanjiList.isEmpty) return const _NoMatches();

    return ListView.separated(
      key: ValueKey(viewModel.searchText),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      separatorBuilder: (_, __) => const Divider(
        height: 1,
        indent: 8,
        endIndent: 8,
      ),
      itemCount: viewModel.filteredKanjiList.length,
      itemBuilder: (context, index) {
        final current = viewModel.filteredKanjiList[index];

        return KanjiListItem(
          kanji: current,
          onPressed: () => viewModel.navigateToKanji(current, index),
        );
      },
    );
  }
}

class _GrammarList extends ViewModelWidget<DictionaryListViewModel> {
  const _GrammarList();

  @override
  Widget build(BuildContext context, DictionaryListViewModel viewModel) {
    if (viewModel.filteredGrammarList.isEmpty) return const _NoMatches();

    return ListView.separated(
      key: ValueKey(viewModel.searchText),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      separatorBuilder: (_, __) => const Divider(
        height: 1,
        indent: 8,
        endIndent: 8,
      ),
      itemCount: viewModel.filteredGrammarList.length,
      itemBuilder: (context, index) {
        final current = viewModel.filteredGrammarList[index];

        return GrammarListItem(
          grammar: current,
          onPressed: () => viewModel.navigateToGrammar(current, index),
        );
      },
    );
  }
}

class _SearchTextField extends StackedHookView<DictionaryListViewModel> {
  const _SearchTextField();

  @override
  Widget builder(BuildContext context, DictionaryListViewModel viewModel) {
    final controller = useTextEditingController(text: viewModel.searchText);
    // Match the app bar title so the text is readable on the app bar color
    final style = DefaultTextStyle.of(context).style;

    return TextField(
      controller: controller,
      autofocus: true,
      autocorrect: false,
      enableIMEPersonalizedLearning: false,
      maxLines: 1,
      textInputAction: TextInputAction.search,
      onChanged: viewModel.searchOnChange,
      inputFormatters: [
        LengthLimitingTextInputFormatter(1000),
        // iOS types curly quotes, which would not match the dictionary text
        FilteringTextInputFormatter.deny(
          RegExp(r'‘|’'),
          replacementString: '\'',
        ),
        FilteringTextInputFormatter.deny(
          RegExp(r'“|”'),
          replacementString: '"',
        ),
      ],
      style: style,
      cursorColor: style.color,
      decoration: InputDecoration(
        hintText: 'Search list',
        hintStyle: style.copyWith(color: style.color?.withValues(alpha: 0.6)),
        border: InputBorder.none,
      ),
    );
  }
}

class _NoMatches extends StatelessWidget {
  const _NoMatches();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Text('No matches in this list', textAlign: TextAlign.center),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text:
                    'This list is currently empty. You can add to it by pressing',
              ),
              WidgetSpan(child: Icon(Icons.star_border)),
              TextSpan(
                text: 'from any vocab, kanji, or grammar page.',
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
