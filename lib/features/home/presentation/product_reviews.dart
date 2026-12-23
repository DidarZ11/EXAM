import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/data/review_repository.dart';

class ProductReviews extends StatefulWidget {
  const ProductReviews(this.repo, this.product, {super.key});
  final ReviewRepository repo;
  final int product;
  @override
  State<ProductReviews> createState() => _ProductReviewsState();
}

class _ProductReviewsState extends State<ProductReviews> {
  late Stream<List<Review>> feed = widget.repo.watch(widget.product);
  int limit = 3;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return StreamBuilder<List<Review>>(
      stream: feed,
      builder: (context, snapshot) {
        final rows = snapshot.data ?? const <Review>[];
        final mine = rows.where((r) => r.uid == widget.repo.uid).firstOrNull;
        final average = rows.isEmpty
            ? null
            : (rows.fold<int>(0, (n, r) => n + r.stars) / rows.length)
                  .toStringAsFixed(1);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(height: 36),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.reviewsTitle,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                if (average != null)
                  Text(
                    '★ $average · ${rows.length}',
                    style: theme.textTheme.titleMedium,
                  ),
              ],
            ),
            if (snapshot.hasError)
              TextButton(
                onPressed: () =>
                    setState(() => feed = widget.repo.watch(widget.product)),
                child: Text('${l.reviewFailed} · ${l.retry}'),
              )
            else if (!snapshot.hasData)
              const LinearProgressIndicator()
            else ...[
              if (rows.isEmpty) Text(l.emptyReviews),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.rate_review_outlined),
                onPressed: () {
                  if (widget.repo.uid == null) {
                    Navigator.pop(context, 'signIn');
                    return;
                  }
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) =>
                        _ReviewEditor(widget.repo, widget.product, mine),
                  );
                },
                label: Text(
                  widget.repo.uid == null
                      ? l.reviewLogin
                      : mine == null
                      ? l.writeReview
                      : l.editReview,
                ),
              ),
              for (final r in [
                ?mine,
                ...rows.where((r) => r != mine),
              ].take(limit))
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              r == mine ? l.myReview : l.reviewAuthor,
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                          if (r.date != null)
                            Text(
                              MaterialLocalizations.of(context)
                                  .formatShortDate(r.date!),
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                      Text(
                        '★' * r.stars + '☆' * (5 - r.stars),
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(r.text),
                    ],
                  ),
                ),
              if (rows.length > limit)
                TextButton(
                  onPressed: () => setState(() => limit += 5),
                  child: Text(l.moreReviews),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _ReviewEditor extends StatefulWidget {
  const _ReviewEditor(this.repo, this.product, this.review);
  final ReviewRepository repo;
  final int product;
  final Review? review;
  @override
  State<_ReviewEditor> createState() => _ReviewEditorState();
}

class _ReviewEditorState extends State<_ReviewEditor> {
  late final input = TextEditingController(text: widget.review?.text);
  late int stars = widget.review?.stars ?? 0;
  bool busy = false, failed = false;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> submit({bool remove = false}) async {
    if (busy) return;
    if (remove) {
      final l = AppLocalizations.of(context);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('${l.remove} · ${l.myReview}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.remove),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await (remove
          ? widget.repo.remove(widget.product)
          : widget.repo.save(widget.product, stars, input.text));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        22,
        20,
        24 +
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.reviewStars, style: Theme.of(context).textTheme.titleLarge),
          Wrap(
            children: [
              for (int i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '${l.reviewStars} · $i',
                  onPressed: busy ? null : () => setState(() => stars = i),
                  icon: Icon(
                    i <= stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 32,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: input,
            minLines: 3,
            maxLines: 5,
            maxLength: 800,
            enabled: !busy,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: l.reviewBody,
              border: const OutlineInputBorder(),
            ),
          ),
          Text(l.reviewPublic, style: Theme.of(context).textTheme.bodySmall),
          if (failed)
            Text(
              l.reviewSaveError,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed:
                busy ||
                    stars == 0 ||
                    input.text.trim().isEmpty ||
                    input.text.length > 800
                ? null
                : () => submit(),
            child: Text(l.save),
          ),
          if (busy) const LinearProgressIndicator(),
          if (widget.review != null)
            TextButton(
              onPressed: busy ? null : () => submit(remove: true),
              child: Text(l.remove),
            ),
        ],
      ),
    );
  }
}
