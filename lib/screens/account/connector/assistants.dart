/// How an assistant takes the connector's address from a phone. Neither adds
/// one from its own app (Claude's is a beta, ChatGPT's says "web only"), so
/// both are done in the phone's browser; the menus' names are the ones the
/// tutorial shows (`../ghost-key/astro/src/content/tutorials/
/// connecting-claude-or-chatgpt.md`). Their menus move: when one does, this
/// and `/m/`'s `assistants.ts` are the places to say so.
class Assistant {
  const Assistant({
    required this.name,
    required this.steps,
    required this.action,
    required this.door,
    required this.note,
    this.copiesAddress = false,
  });

  final String name;
  final List<String> steps;

  /// The button that leaves for the browser.
  final String action;
  final Uri Function(String url) door;
  final String note;

  /// Its page takes no address in the link, so the button leaves it on the
  /// clipboard.
  final bool copiesAddress;
}

final List<Assistant> assistants = [
  Assistant(
    name: 'Claude',
    steps: const [
      "Open Claude in your browser. Ghostkey's name and address are already filled in.",
      'Press Continue, and Claude brings you to a Ghostkey page.',
      'Sign in if it asks you to, then press Allow Claude.',
    ],
    action: 'Open Claude',
    door: (url) => Uri.https('claude.ai', '/customize/connectors', {
      'modal': 'add-custom-connector',
      'connectorName': 'Ghostkey',
      'connectorUrl': url,
    }),
    note:
        'If the Claude app opens instead, go to claude.ai/customize/connectors in your browser and add a custom '
        'connector with the address above. Once it is added, Ghostkey is in the Claude app too.',
  ),
  Assistant(
    name: 'ChatGPT',
    steps: const [
      'Open ChatGPT in your browser, then open Plugins from its sidebar.',
      'Press Add, then Add custom MCP server. Call it Ghostkey, paste the address, and pick OAuth.',
      'Tick I understand and want to continue, then press Create as a plugin.',
      'On the Ghostkey page, sign in if it asks you to, then press Allow ChatGPT.',
    ],
    action: 'Copy and open ChatGPT',
    door: (_) => Uri.https('chatgpt.com', '/'),
    note:
        "ChatGPT's app can't add this, only its website can, and only on some of its plans. "
        "If you don't see Plugins on your phone, do these steps on a computer.",
    copiesAddress: true,
  ),
];
