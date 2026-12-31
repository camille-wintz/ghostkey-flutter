import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../ds/tokens.dart';
import '../../../ui/field.dart';
import '../../../ui/room_back_button.dart';
import '../../../ui/room_bar_action.dart';
import '../../../ui/room_title_bar.dart';

/// A list page's search by title: whether its field is up, and what is typed.
class NavSearch extends ChangeNotifier {
  NavSearch() {
    field.addListener(notifyListeners);
  }

  final TextEditingController field = TextEditingController();
  bool _open = false;

  bool get open => _open;
  String get query => field.text.trim();

  void show() {
    _open = true;
    notifyListeners();
  }

  void close() {
    _open = false;
    field.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }
}

/// The bar over the chapters and the notes: the book, its count, and a search
/// that takes the bar's place while it is up. Back then closes the search, and
/// so does the phone's own.
class NavBar extends StatelessWidget {
  const NavBar({
    super.key,
    required this.title,
    required this.reading,
    required this.findLabel,
    required this.search,
    required this.onBack,
  });
  final String title;

  /// Null while the book is still loading.
  final String? reading;
  final String findLabel;
  final NavSearch search;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !search.open,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) search.close();
    },
    child: search.open
        ? Container(
            height: 56,
            padding: const EdgeInsets.fromLTRB(6, 0, 20, 0),
            child: Row(
              children: [
                RoomBackButton(onPressed: search.close, semanticLabel: 'Close the search'),
                const SizedBox(width: 4),
                Expanded(
                  child: GkField(
                    controller: search.field,
                    placeholder: findLabel,
                    autofocus: true,
                    autocorrect: false,
                    textInputAction: TextInputAction.search,
                  ),
                ),
              ],
            ),
          )
        : ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Center(
              heightFactor: 1,
              child: RoomTitleBar(
                title: title,
                onBack: onBack,
                line: false,
                subtitle: reading == null
                    ? null
                    : Text(reading!, style: DsStyle.eyebrow().copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                trailing: RoomBarAction(icon: LucideIcons.search, onPressed: search.show, semanticLabel: findLabel),
              ),
            ),
          ),
  );
}
