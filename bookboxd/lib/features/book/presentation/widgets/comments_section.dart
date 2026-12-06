import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../core/models/app_user.dart';
import '../../../../core/models/book.dart';
import '../../../../core/models/book_comment.dart';
import '../../../../core/providers.dart';
import '../../../../core/utils/text_utils.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/interactions_repository.dart';
import '../../providers.dart';

/// Write a comment, read everyone's comments (newest first), and edit or
/// delete your own.
class CommentsSection extends ConsumerStatefulWidget {
  final Book book;

  const CommentsSection({super.key, required this.book});

  @override
  ConsumerState<CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends ConsumerState<CommentsSection> {
  final _controller = TextEditingController();
  bool _posting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  InteractionsRepository get _repository =>
      ref.read(interactionsRepositoryProvider);

  Future<void> _post(AppUser user) async {
    final text = _controller.text.trim();
    if (text.isEmpty || _posting) {
      return;
    }
    setState(() => _posting = true);
    try {
      await _repository.addComment(user, widget.book.toSnapshot(), text);
      _controller.clear();
      if (mounted) {
        FocusScope.of(context).unfocus();
      }
    } catch (_) {
      if (mounted) {
        showSnack(context, "Couldn't post your comment. Try again.");
      }
    } finally {
      if (mounted) {
        setState(() => _posting = false);
      }
    }
  }

  Future<void> _edit(BookComment comment) async {
    final newText = await showDialog<String>(
      context: context,
      builder: (context) => _EditCommentDialog(initialText: comment.text),
    );
    final text = newText?.trim() ?? '';
    if (text.isEmpty || text == comment.text) {
      return;
    }
    try {
      await _repository.editComment(comment, text);
    } catch (_) {
      if (mounted) {
        showSnack(context, "Couldn't save your changes. Try again.");
      }
    }
  }

  Future<void> _delete(BookComment comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete comment?'),
        content: const Text("This can't be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const ValueKey('confirm-delete'),
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    try {
      await _repository.deleteComment(comment);
    } catch (_) {
      if (mounted) {
        showSnack(context, "Couldn't delete your comment. Try again.");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final user = ref.watch(signedInUserProvider);
    final comments = ref.watch(bookCommentsProvider(widget.book.id));
    final canSend = !_posting && _controller.text.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Comments',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        if (user == null)
          Text(
            'Sign in to write a comment.',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('comment-field'),
                  controller: _controller,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: maxCommentLength,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}), // Updates the send button.
                  decoration: const InputDecoration(
                    hintText: 'Write a comment…',
                    counterText: '', // Hide the "0/1000" counter.
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                key: const ValueKey('comment-send'),
                tooltip: 'Post comment',
                onPressed: canSend ? () => _post(user) : null,
                icon: _posting
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
              ),
            ],
          ),
        const SizedBox(height: 8),
        comments.when(
          data: (list) => list.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'No comments yet. Be the first!',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (final comment in list)
                      _CommentTile(
                        key: ValueKey('comment-${comment.id}'),
                        comment: comment,
                        isMine: comment.uid == user?.uid,
                        onEdit: () => _edit(comment),
                        onDelete: () => _delete(comment),
                      ),
                  ],
                ),
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, stackTrace) => ErrorRetry(
            message: "Couldn't load comments.",
            onRetry: () =>
                ref.invalidate(bookCommentsProvider(widget.book.id)),
          ),
        ),
      ],
    );
  }
}

class _CommentTile extends StatelessWidget {
  final BookComment comment;
  final bool isMine;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CommentTile({
    super.key,
    required this.comment,
    required this.isMine,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final initial = comment.username.isEmpty
        ? '?'
        : comment.username.substring(0, 1).toUpperCase();
    final date = formatRelativeDate(comment.createdAt);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.surfaceHigh,
            child: Text(initial),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: comment.username,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(
                        text: '  $date${comment.isEdited ? ' · edited' : ''}',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: 2),
                Text(comment.text, style: textTheme.bodyMedium),
              ],
            ),
          ),
          if (isMine)
            PopupMenuButton<String>(
              key: ValueKey('comment-menu-${comment.id}'),
              tooltip: 'Comment options',
              icon: const Icon(Icons.more_vert, size: 20),
              onSelected: (value) {
                if (value == 'edit') {
                  onEdit();
                } else {
                  onDelete();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    'Delete',
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _EditCommentDialog extends StatefulWidget {
  final String initialText;

  const _EditCommentDialog({required this.initialText});

  @override
  State<_EditCommentDialog> createState() => _EditCommentDialogState();
}

class _EditCommentDialogState extends State<_EditCommentDialog> {
  late final _controller = TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit comment'),
      content: TextField(
        key: const ValueKey('edit-comment-field'),
        controller: _controller,
        autofocus: true,
        minLines: 1,
        maxLines: 6,
        maxLength: maxCommentLength,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: const ValueKey('save-comment'),
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
