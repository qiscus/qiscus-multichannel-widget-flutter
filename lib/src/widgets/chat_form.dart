import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qiscus_chat_sdk/qiscus_chat_sdk.dart';

import '../provider.dart';
import '../providers/replied_message_provider.dart';
import '../utils/colors.dart';
import '../utils/resolve_event.dart';
import 'location_picker_sheet.dart';

class QChatForm extends ConsumerStatefulWidget {
  const QChatForm({super.key});

  @override
  ConsumerState<QChatForm> createState() => _QChatFormState();
}

class _QChatFormState extends ConsumerState<QChatForm> {
  final TextEditingController _messageController = TextEditingController();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var files = ref.watch(uploadNotifierProvider);

    // App sessional: room yang sudah resolved tidak boleh dipakai lagi,
    // customer memulai sesi baru lewat initiateChat() (sama seperti widget
    // Android "Start New Chat"). App non-sessional tetap memakai form: pesan
    // berikutnya membuka ulang room yang sama.
    var hideForm = shouldHideChatForm(
      isResolved: ref.watch(isResolvedProvider),
      isSessional: ref.watch(isSessionalProvider),
    );
    if (hideForm) return _buildNewChatPanel();

    var theme = ref.watch(appThemeConfigProvider);
    var replyBgColor = theme.replyBackgroundColor;
    var replyTopBorderColor = theme.replyContainerTopBorderColor;
    var replyLeftBorderColor = theme.replyContainerLeftBorderColor;
    var replyFgColor = theme.replyTextColor;
    var borderColor = theme.fieldChatBorderColor;

    var repliedComment = ref.watch(repliedMessageProvider);
    var accountName =
        ref.watch(accountProvider.select((v) => v.asData?.value.name));

    var account = ref.watch(accountProvider);
    var locationEnabled = ref.watch(locationEnabledProvider);

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: borderColor),
    );

    return Column(
      children: [
        for (var file in files) _buildUploadIndicatorItem(file),
        if (repliedComment != null)
          Container(
            height: 70,
            width: double.infinity,
            decoration: BoxDecoration(
              color: replyBgColor,
              border: Border(
                top: BorderSide(
                  width: 1,
                  color: replyTopBorderColor,
                ),
                left: BorderSide(width: 4, color: replyLeftBorderColor),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          repliedComment.sender.name == accountName
                              ? 'You'
                              : repliedComment.sender.name,
                          style: TextStyle(
                            color: replyLeftBorderColor,
                            fontSize: 11,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            repliedComment.text,
                            style: TextStyle(
                              color: replyFgColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      ref.read(repliedMessageProvider.notifier).state = null;
                    },
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: "#fafafa".toColor(),
            border: Border(
              top: BorderSide(width: 1, color: "#e3e3e3".toColor()),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.only(top: 10, bottom: 10),
            color: theme.sendContainerBackgroundColor,
            child: SafeArea(
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      TextButton(
                        onPressed: () async {
                          showModalBottomSheet(
                            context: context,
                            builder: (c) => _modalBottomSheet(
                              c,
                              locationEnabled: locationEnabled,
                            ),
                            isDismissible: true,
                            // isScrollControlled: true,
                            elevation: 2,
                          );
                        },
                        child: Image.asset(
                          'lib/src/assets/ic-add.png',
                          package: 'qiscus_multichannel_widget',
                          color: theme.sendContainerColor,
                        ),
                      ),
                      Expanded(
                        child: Container(
                          color: Colors.white,
                          child: TextField(
                            enabled: account.hasValue,
                            controller: _messageController,
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.newline,
                            minLines: 1,
                            maxLines: 3,
                            decoration: InputDecoration(
                              hintText: 'Your message here...',
                              disabledBorder: border,
                              enabledBorder: border,
                              focusedBorder: border,
                            ),
                            style: TextStyle(
                              color: theme.fieldChatTextColor,
                            ),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _onSubmit(
                          repliedMessage: repliedComment,
                        ),
                        child: Image.asset(
                          'lib/src/assets/ic-send.png',
                          package: 'qiscus_multichannel_widget',
                          color: theme.sendContainerColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  bool _startingNewChat = false;

  Future<void> _startNewChat() async {
    if (_startingNewChat) return;
    setState(() => _startingNewChat = true);
    try {
      // initiateChat() membuat room baru untuk app sessional dan meng-update
      // isResolvedProvider dari respons server, sehingga form muncul lagi.
      await ref.read(initiateChatProvider).call();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Failed to start a new chat')),
        );
      }
    } finally {
      if (mounted) setState(() => _startingNewChat = false);
    }
  }

  Widget _buildNewChatPanel() {
    var theme = ref.watch(appThemeConfigProvider);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.sendContainerBackgroundColor,
        border: Border(
          top: BorderSide(width: 1, color: "#e3e3e3".toColor()),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            key: const Key('qmc-new-chat-button'),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.sendContainerColor,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onPressed: _startingNewChat ? null : _startNewChat,
            child: _startingNewChat
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Start New Chat'),
          ),
        ),
      ),
    );
  }

  Widget _buildUploadIndicatorItem(QUpload file) {
    return Container(
      color: Colors.grey[200],
      height: 55,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Row(
          children: [
            Expanded(child: Text(file.file.uri.pathSegments.last)),
            TextButton(
              onPressed: () {
                ref.read(uploadNotifierProvider.notifier).cancel(file);
              },
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  const Icon(Icons.close, color: Colors.black),
                  CircularProgressIndicator(
                    value: file.progress,
                    strokeWidth: 5,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onSubmit({QMessage? repliedMessage}) async {
    var text = _messageController.text;

    if (text.trim().isEmpty) return;

    QMessage message;
    if (repliedMessage != null) {
      message = await ref.read(QMultichannel.provider).generateReplyMessage(
            text: text,
            repliedMessage: repliedMessage,
          );
    } else {
      message =
          await ref.read(QMultichannel.provider).generateMessage(text: text);
    }

    await ref.read(QMultichannel.provider).sendMessage(message);
    _messageController.clear();
    if (repliedMessage != null) {
      ref.read(repliedMessageProvider.notifier).state = null;
    }
  }

  Widget _modalBottomSheet(
    BuildContext context, {
    bool locationEnabled = false,
  }) {
    var iconColor = const Color.fromARGB(255, 85, 178, 154);
    var textColor = Colors.black87;

    return SizedBox(
      height: locationEnabled ? 258 : 200,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 50.0),
        child: Column(
          // direction: Axis.vertical,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.max,
          children: <Widget>[
            Container(
              width: double.infinity,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 5.0,
              ),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(10),
                  alignment: Alignment.centerLeft,
                ),
                icon: Icon(
                  Icons.image,
                  color: iconColor,
                ),
                label: Text(
                  'Image',
                  style: TextStyle(color: textColor),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  FilePicker.platform
                      .pickFiles(type: FileType.image)
                      .then((v) => _fileChoosed(v));
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 5.0,
              ),
              width: double.infinity,
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(10),
                  alignment: Alignment.centerLeft,
                ),
                icon: Icon(
                  Icons.attach_file,
                  color: iconColor,
                ),
                label: Text(
                  'File',
                  style: TextStyle(
                    color: textColor,
                  ),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  FilePicker.platform
                      .pickFiles(type: FileType.any)
                      .then((v) => _fileChoosed(v));
                },
              ),
            ),
            if (locationEnabled)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10.0,
                  vertical: 5.0,
                ),
                width: double.infinity,
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(10),
                    alignment: Alignment.centerLeft,
                  ),
                  icon: Icon(
                    Icons.location_on,
                    color: iconColor,
                  ),
                  label: Text(
                    'Location',
                    style: TextStyle(
                      color: textColor,
                    ),
                  ),
                  onPressed: () {
                    // Replace the menu sheet with the map picker. Use the
                    // chat form's context (inside the widget's ProviderScope),
                    // not the menu sheet's context.
                    Navigator.pop(context);
                    showQLocationPicker(this.context);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _fileChoosed(FilePickerResult? value) {
    if (value == null) return;
    var files = value.files
        .where((v) => v.path != null)
        .map((v) => File(v.path!))
        .toList();

    for (var file in files) {
      ref.read(uploadNotifierProvider.notifier).add(file);
    }
  }
}
