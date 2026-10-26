import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../strings_sv.dart';

class ArticleSearchField extends ConsumerStatefulWidget {
  const ArticleSearchField({super.key, required this.query});

  final StateProvider<String> query;

  @override
  ConsumerState<ArticleSearchField> createState() => _ArticleSearchFieldState();
}

class _ArticleSearchFieldState extends ConsumerState<ArticleSearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(widget.query));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(widget.query, (previous, next) {
      if (next != _controller.text) {
        _controller.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      }
    });

    return TextField(
      controller: _controller,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        hintText: StringsSv.searchArticles,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _controller.clear();
                  ref.read(widget.query.notifier).state = '';
                },
              ),
        filled: true,
        fillColor: Colors.white,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
      ),
      onChanged: (value) {
        ref.read(widget.query.notifier).state = value;
        setState(() {});
      },
    );
  }
}
