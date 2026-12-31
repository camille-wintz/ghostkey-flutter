import 'package:flutter/material.dart';

import '../../../ds/tokens.dart';
import '../../../ui/room_subtitle.dart';
import '../../../ui/room_title_bar.dart';

/// A page about what the book used to be, over the room: a bar to go back by,
/// what it shows, and the restore at its foot when there is one.
class RecoveryPage extends StatelessWidget {
  const RecoveryPage({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.trailing,
    this.footer,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget body;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Ds.void_,
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          RoomTitleBar(
            title: title,
            subtitle: subtitle == null ? null : RoomSubtitle(subtitle!),
            backLabel: 'Back',
            onBack: () => Navigator.of(context).maybePop(),
            trailing: trailing == null ? null : Center(child: trailing),
          ),
          Expanded(child: body),
          ?footer,
        ],
      ),
    ),
  );
}
