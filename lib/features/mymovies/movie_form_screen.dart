import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/error_text.dart';
import '../../core/providers.dart';
import '../../core/youtube.dart';
import '../../data/models/movie.dart';
import '../../widgets/state_views.dart';
import 'custom_movie_controller.dart';

/// Form them phim moi (movieId == null) hoac sua phim da co.
class MovieFormScreen extends ConsumerStatefulWidget {
  const MovieFormScreen({super.key, this.movieId});
  final int? movieId;

  @override
  ConsumerState<MovieFormScreen> createState() => _MovieFormScreenState();
}

class _MovieFormScreenState extends ConsumerState<MovieFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _year = TextEditingController();
  final _runtime = TextEditingController();
  final _genres = TextEditingController();
  final _overview = TextEditingController();
  final _poster = TextEditingController();
  final _trailer = TextEditingController();

  Movie? _existing; // phim dang sua (null khi them moi)
  bool _loading = false; // dang nap du lieu cu
  bool _saving = false;
  String? _loadError;

  bool get _isEdit => widget.movieId != null;

  @override
  void initState() {
    super.initState();
    _loading = _isEdit;
    if (_isEdit) _load();
  }

  Future<void> _load() async {
    if (!_loading) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      final m = await ref.read(movieDetailProvider(widget.movieId!).future);
      _existing = m;
      _title.text = m.title;
      _year.text = m.year == '—' ? '' : m.year;
      _runtime.text = m.runtime?.toString() ?? '';
      _genres.text = m.genres.join(', ');
      _overview.text = m.overview;
      _poster.text = m.posterPath ?? '';
      _trailer.text = m.trailerKey == null ? '' : 'https://youtu.be/${m.trailerKey}';
    } catch (e) {
      _loadError = describeError(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    for (final c in [_title, _year, _runtime, _genres, _overview, _poster, _trailer]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v, String message) =>
      (v == null || v.trim().isEmpty) ? message : null;

  String? _validateYear(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return null;
    final y = int.tryParse(s);
    if (y == null || s.length != 4 || y < 1888 || y > DateTime.now().year + 10) {
      return 'Năm không hợp lệ (ví dụ 2024)';
    }
    return null;
  }

  String? _validateRuntime(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return null;
    final n = int.tryParse(s);
    return (n == null || n < 1 || n > 600) ? 'Thời lượng từ 1 đến 600 phút' : null;
  }

  String? _validateUrl(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return null;
    final ok = Uri.tryParse(s)?.hasAbsolutePath == true && s.startsWith('http');
    return ok ? null : 'Link ảnh phải bắt đầu bằng http hoặc https';
  }

  String? _validateTrailer(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return null;
    return parseYoutubeId(s) == null ? 'Link YouTube không hợp lệ' : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final year = _year.text.trim();
      // Giu nguyen ngay/thang cu neu nam khong doi.
      final releaseDate = year.isEmpty
          ? null
          : (_existing != null && _existing!.year == year ? _existing!.releaseDate : '$year-01-01');
      final poster = _poster.text.trim();

      final movie = Movie(
        id: _existing?.id ?? 0, // 0 = phim moi, notifier se cap id
        title: _title.text.trim(),
        overview: _overview.text.trim(),
        posterPath: poster.isEmpty ? null : poster,
        backdropPath: poster.isEmpty ? null : poster,
        releaseDate: releaseDate,
        voteAverage: _existing?.voteAverage ?? 0,
        runtime: int.tryParse(_runtime.text.trim()),
        genres: _genres.text
            .split(',')
            .map((g) => g.trim())
            .where((g) => g.isNotEmpty)
            .toList(),
        trailerKey: parseYoutubeId(_trailer.text),
      );

      await ref.read(customMoviesProvider.notifier).save(movie);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_isEdit ? 'Đã cập nhật phim' : 'Đã thêm phim mới')));
      context.pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(describeError(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Sửa phim' : 'Thêm phim')),
      body: _loading
          ? const LoadingView()
          : _loadError != null
              ? ErrorView(message: _loadError!, onRetry: _load)
              : Form(
                  key: _formKey,
                  child: ListView(padding: const EdgeInsets.all(16), children: [
                    TextFormField(
                      controller: _title,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                          labelText: 'Tên phim *', border: OutlineInputBorder()),
                      validator: (v) => _required(v, 'Hãy nhập tên phim'),
                    ),
                    const SizedBox(height: 12),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: TextFormField(
                          controller: _year,
                          keyboardType: TextInputType.number,
                          maxLength: 4,
                          decoration: const InputDecoration(
                              labelText: 'Năm', border: OutlineInputBorder(), counterText: ''),
                          validator: _validateYear,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _runtime,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Thời lượng (phút)', border: OutlineInputBorder()),
                          validator: _validateRuntime,
                        ),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _genres,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                          labelText: 'Thể loại (cách nhau bằng dấu phẩy)',
                          hintText: 'Hành động, Phiêu lưu',
                          border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _overview,
                      maxLines: 4,
                      decoration: const InputDecoration(
                          labelText: 'Mô tả', alignLabelWithHint: true, border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _poster,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                          labelText: 'Link ảnh poster (tuỳ chọn)',
                          hintText: 'https://...',
                          border: OutlineInputBorder()),
                      validator: _validateUrl,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _trailer,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                          labelText: 'Link trailer YouTube (tuỳ chọn)',
                          hintText: 'https://www.youtube.com/watch?v=...',
                          helperText: 'App sẽ phát 30 giây đầu của video này',
                          border: OutlineInputBorder()),
                      validator: _validateTrailer,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.save),
                      label: Text(_isEdit ? 'Lưu thay đổi' : 'Thêm phim'),
                    ),
                  ]),
                ),
    );
  }
}
