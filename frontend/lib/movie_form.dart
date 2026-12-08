import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';

class MovieFormPage extends StatefulWidget {
  const MovieFormPage({super.key, this.movie});

  final Movie? movie;

  @override
  State<MovieFormPage> createState() => _MovieFormPageState();
}

class _MovieFormPageState extends State<MovieFormPage> {
  final _form = GlobalKey<FormState>();
  final Movie _values = {};
  bool _saving = false;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    setState(() => _saving = true);
    try {
      final saved = await saveMovie(_values, id: widget.movie?['id']);
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Widget _text(String name, String label, {int maxLines = 1, String? Function(String)? validate}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
          initialValue: widget.movie?[name],
          maxLines: maxLines,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
          validator: (value) => validate?.call(value!.trim()),
          onSaved: (value) => _values[name] = value!.trim(),
        ),
      );

  Widget _number(String name, String label, int min, int max) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      initialValue: widget.movie?[name]?.toString(),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      validator: (value) {
        final number = int.tryParse(value!);
        return number == null || number < min || number > max ? 'Nhập số từ $min đến $max' : null;
      },
      onSaved: (value) => _values[name] = int.parse(value!),
    ),
  );

  String? _required(String value) => value.isEmpty ? 'Không được để trống' : null;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.movie == null ? 'Thêm phim' : 'Sửa phim')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Form(
          key: _form,
          // Không dùng ListView: ô cuộn khuất sẽ bị hủy và mất dữ liệu đã nhập.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _text('title', 'Tên phim *', validate: _required),
                _text('genre', 'Thể loại *', validate: _required),
                _number('year', 'Năm phát hành *', 1888, 2100),
                _number('duration', 'Thời lượng (phút) *', 1, 10000),
                _text('director', 'Đạo diễn'),
                _text(
                  'poster_url',
                  'Link ảnh poster',
                  validate: (value) => value.isEmpty || value.startsWith(RegExp('https?://'))
                      ? null
                      : 'Link phải bắt đầu bằng http:// hoặc https://',
                ),
                _text('description', 'Mô tả', maxLines: 4),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Đang lưu...' : 'Lưu'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
