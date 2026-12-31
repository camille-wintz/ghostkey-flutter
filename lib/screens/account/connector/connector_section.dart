import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../access/capability.dart';
import '../../../ds/tokens.dart';
import '../../../server/connector/api.dart';
import '../../../server/dto/connector.dart';
import '../../../server/errors.dart';
import '../../../server/providers.dart';
import '../../../ui/button.dart';
import '../../../ui/confirm_sheet.dart';
import '../../../ui/lock_notice.dart';
import '../../../ui/notice_modal.dart';
import '../../../ui/text.dart';
import 'connect_sheet.dart';
import 'connection_row.dart';

/// The author's own Claude or ChatGPT in their books (the desk's Apps tab,
/// `ConnectorTab.tsx`): the apps connected now, each with its disconnect, and
/// the door to the address and the steps.
class ConnectorSection extends ConsumerStatefulWidget {
  const ConnectorSection({super.key, this.canConnect = true, this.disconnect = disconnectConnection});

  /// Off while the account is suspended: what is connected can still be cut.
  final bool canConnect;
  final Future<void> Function(String clientId) disconnect;

  @override
  ConsumerState<ConnectorSection> createState() => _ConnectorSectionState();
}

class _ConnectorSectionState extends ConsumerState<ConnectorSection> {
  late final AppLifecycleListener _lifecycle;
  final Set<String> _leaving = {};

  @override
  void initState() {
    super.initState();
    // The connecting itself happens in the browser, so coming back from it is
    // when the list has something new to say.
    _lifecycle = AppLifecycleListener(onShow: () => ref.invalidate(connectionsProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _disconnect(Connection connection) async {
    final yes = await showConfirmSheet(
      context,
      eyebrow: 'Connected app',
      title: 'Disconnect ${connection.name}?',
      message:
          'It loses access to your books right away. '
          'Everything it saved in them stays, and you can connect it again later.',
      confirmLabel: 'Disconnect',
      destructive: true,
    );
    if (!yes || !mounted) return;
    setState(() => _leaving.add(connection.clientId));
    try {
      await widget.disconnect(connection.clientId);
      if (!mounted) return;
      ref.invalidate(connectionsProvider);
      // The row stays busy until the list without it is here. A list that
      // fails to come says so itself.
      await ref.read(connectionsProvider.future).then((_) {}, onError: (_) {});
      if (mounted) setState(() => _leaving.remove(connection.clientId));
    } catch (e) {
      debugPrint('[account] disconnect failed: $e');
      if (!mounted) return;
      setState(() => _leaving.remove(connection.clientId));
      await showNoticeModal(
        context,
        eyebrow: 'Something went wrong',
        title: '${connection.name} is still connected',
        action: 'OK',
        children: [NoticeText(messageFor(e))],
      );
    }
  }

  void _connect() {
    final gate = ref.read(capabilityProvider('connector.mcp'));
    if (!gate.granted) return explainLock(context, gate, 'Connecting an app');
    showConnectSheet(context, url: connectorUrl);
  }

  @override
  Widget build(BuildContext context) {
    final connections = ref.watch(connectionsProvider);
    ref.watch(capabilityProvider('connector.mcp'));
    final list = connections.value ?? const <Connection>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Eyebrow('Claude and ChatGPT'),
        const SizedBox(height: 6),
        Text(
          'Your own assistant can read your books and save what you decide straight into them.',
          style: DsStyle.prose(DsText.prose, color: Ds.soft).copyWith(fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 12),
        if (connections.hasError) ...[
          UiText("Couldn't fetch your connected apps.", step: DsText.ui, color: Ds.destructive),
          const SizedBox(height: 12),
        ],
        for (final connection in list) ...[
          ConnectionRow(
            key: ValueKey(connection.clientId),
            connection: connection,
            busy: _leaving.contains(connection.clientId),
            onDisconnect: () => _disconnect(connection),
          ),
          const SizedBox(height: 10),
        ],
        if (widget.canConnect)
          GkButton(
            label: list.isEmpty ? 'Connect an app' : 'Connect another app',
            wide: true,
            leading: const Icon(LucideIcons.plug, size: 14),
            onPressed: _connect,
          ),
      ],
    );
  }
}
