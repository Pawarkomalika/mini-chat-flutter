import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MiniChatApp());
}

class ChatMessage {
  ChatMessage({
    required this.sender,
    required this.english,
    required this.telugu,
    required this.time,
    this.showTelugu = false,
  });

  final String sender;
  final String english;
  final String telugu;
  final String time;
  bool showTelugu;

  bool get isMe => sender == 'Me';

  Map<String, dynamic> toJson() => {
        'sender': sender,
        'english': english,
        'telugu': telugu,
        'time': time,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        sender: json['sender'] as String,
        english: json['english'] as String,
        telugu: (json['telugu'] as String?) ?? '',
        time: json['time'] as String,
      );
}

class MiniChatApp extends StatefulWidget {
  const MiniChatApp({super.key});

  @override
  State<MiniChatApp> createState() => _MiniChatAppState();
}

class _MiniChatAppState extends State<MiniChatApp> {
  bool isDark = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mini Chat',
      debugShowCheckedModeBanner: false,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: ChatScreen(
        isDark: isDark,
        onThemeChanged: () => setState(() => isDark = !isDark),
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.isDark,
    required this.onThemeChanged,
  });

  final bool isDark;
  final VoidCallback onThemeChanged;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  List<ChatMessage> messages = [];
  int unreadCount = 0;
  bool isLoading = true;

  static const String messagesKey = 'mini_chat_messages';
  static const String unreadKey = 'mini_chat_unread';

  @override
  void initState() {
    super.initState();
    loadChat();
  }

  List<ChatMessage> sampleMessages() {
    return [
      ChatMessage(
        sender: 'Ravi',
        english: 'Good morning!',
        telugu: 'శుభోదయం!',
        time: '9:00 AM',
      ),
      ChatMessage(
        sender: 'Me',
        english: 'How are you?',
        telugu: 'మీరు ఎలా ఉన్నారు?',
        time: '9:01 AM',
      ),
      ChatMessage(
        sender: 'Ravi',
        english: 'I am fine, thank you.',
        telugu: 'నేను బాగున్నాను, ధన్యవాదాలు.',
        time: '9:02 AM',
      ),
      ChatMessage(
        sender: 'Ravi',
        english: 'Are you coming to the meeting?',
        telugu: 'మీరు సమావేశానికి వస్తున్నారా?',
        time: '9:03 AM',
      ),
      ChatMessage(
        sender: 'Me',
        english: 'Yes, I will be there at 10.',
        telugu: 'అవును, నేను 10 గంటలకు అక్కడ ఉంటాను.',
        time: '9:04 AM',
      ),
    ];
  }

  Future<void> loadChat() async {
    final prefs = await SharedPreferences.getInstance();
    final savedMessages = prefs.getString(messagesKey);

    if (savedMessages == null) {
      messages = sampleMessages();
      unreadCount = 3; // The three sample messages from Ravi are treated as unread.
      await saveChat();
    } else {
      final decoded = jsonDecode(savedMessages) as List<dynamic>;
      messages = decoded
          .map((item) =>
              ChatMessage.fromJson(item as Map<String, dynamic>))
          .toList();
      unreadCount = prefs.getInt(unreadKey) ?? 0;
    }

    if (!mounted) return;
    setState(() => isLoading = false);
    scrollToBottom();
  }

  Future<void> saveChat() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(messages.map((message) => message.toJson()).toList());
    await prefs.setString(messagesKey, encoded);
    await prefs.setInt(unreadKey, unreadCount);
  }

  String currentTime() {
    final now = TimeOfDay.now();
    return now.format(context);
  }

  Future<void> sendMessage() async {
    final text = messageController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      messages.add(
        ChatMessage(
          sender: 'Me',
          english: text,
          telugu: '',
          time: currentTime(),
        ),
      );
      messageController.clear();
    });

    await saveChat();
    scrollToBottom();
  }

  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> markMessagesRead() async {
    setState(() => unreadCount = 0);
    await saveChat();
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSend = messageController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mini Chat'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text('Unread: $unreadCount'),
            ),
          ),
          IconButton(
            tooltip: 'Mark all as read',
            onPressed: unreadCount == 0 ? null : markMessagesRead,
            icon: const Icon(Icons.mark_chat_read_outlined),
          ),
          IconButton(
            tooltip: 'Change theme',
            onPressed: widget.onThemeChanged,
            icon: Icon(widget.isDark ? Icons.light_mode : Icons.dark_mode),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      return MessageBubble(
                        message: messages[index],
                        onTranslate: () {
                          setState(() {
                            messages[index].showTelugu =
                                !messages[index].showTelugu;
                          });
                        },
                      );
                    },
                  ),
                ),
                MessageInput(
                  controller: messageController,
                  onSend: sendMessage,
                  onChanged: () => setState(() {}),
                  canSend: canSend,
                ),
              ],
            ),
    );
  }
}

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.onTranslate,
  });

  final ChatMessage message;
  final VoidCallback onTranslate;

  @override
  Widget build(BuildContext context) {
    final alignment =
        message.isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bubbleColor = message.isMe
        ? Theme.of(context).colorScheme.primaryContainer
        : Theme.of(context).colorScheme.surfaceContainerHighest;

    return Column(
      crossAxisAlignment: alignment,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 300),
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.showTelugu && message.telugu.isNotEmpty
                    ? message.telugu
                    : message.english,
                style: const TextStyle(fontSize: 16),
              ),
              if (message.telugu.isNotEmpty)
                TextButton(
                  onPressed: onTranslate,
                  child: Text(
                    message.showTelugu ? 'Show English' : 'Translate',
                  ),
                ),
              Text(
                message.time,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class MessageInput extends StatelessWidget {
  const MessageInput({
    super.key,
    required this.controller,
    required this.onSend,
    required this.onChanged,
    required this.canSend,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onChanged;
  final bool canSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: (_) => onChanged(),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => canSend ? onSend() : null,
                decoration: const InputDecoration(
                  hintText: 'Type a message...',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: canSend ? onSend : null,
              child: const Text('Send'),
            ),
          ],
        ),
      ),
    );
  }
}
