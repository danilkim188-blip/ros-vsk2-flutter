import 'package:flutter/material.dart';

import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class DevDayRegistration extends StatefulWidget {
  const DevDayRegistration({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  State<DevDayRegistration> createState() => _DevDayRegistrationState();
}

class _DevDayRegistrationState extends State<DevDayRegistration> {

  static const _firebaseKey = 'REPLACE_WITH_FIREBASE_WEB_API_KEY';
  final _authForm = GlobalKey<FormState>();
  final _accountEmail = TextEditingController();
  final _password = TextEditingController();
  Timer? _sessionExpiry;
  String? _signedInEmail;
  String? _authError;
  bool _submitting = false;

  void _signOut() {
    _sessionExpiry?.cancel();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() {
      _signedInEmail = null;
      _authError = null;
      _name.clear();
      _email.clear();
      _accountEmail.clear();
      _password.clear();
      _topics.clear();
      _level = null;
      _format = 'Очно';
      _sessions = 2;
      _reminder = true;
      _materials = false;
    });
  }

  Future<void> _authenticate({required bool createAccount}) async {
    if (_submitting || !_authForm.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() { _submitting = true; _authError = null; });
    try {
      final operation = createAccount ? 'signUp' : 'signInWithPassword';
      final endpoint = Uri.https('identitytoolkit.googleapis.com', '/v1/accounts:$operation', {'key': _firebaseKey});
      final response = await http.post(
        endpoint,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': _accountEmail.text.trim(), 'password': _password.text, 'returnSecureToken': true}),
      ).timeout(const Duration(seconds: 15));
      final result = jsonDecode(response.body) as Map<String, dynamic>;
      if (!mounted) return;
      if (response.statusCode == 200 && result['idToken'] is String && result['email'] is String) {
        final seconds = int.tryParse(result['expiresIn']?.toString() ?? '') ?? 3600;
        _sessionExpiry?.cancel();
        _sessionExpiry = Timer(Duration(seconds: seconds), _signOut);
        _password.clear();
        setState(() => _signedInEmail = result['email'] as String);
      } else {
        final error = result['error'];
        final code = error is Map ? error['message'] : null;
        setState(() => _authError = switch (code) {
          'EMAIL_EXISTS' => 'Этот адрес уже зарегистрирован. Войдите с паролем.',
          'INVALID_LOGIN_CREDENTIALS' || 'INVALID_PASSWORD' || 'EMAIL_NOT_FOUND' => 'Проверьте почту и пароль.',
          'USER_DISABLED' => 'Этот аккаунт отключён.',
          'TOO_MANY_ATTEMPTS_TRY_LATER' => 'Слишком много попыток. Попробуйте позже.',
          _ => 'Firebase не подтвердил вход. Проверьте данные и повторите попытку.',
        });
      }
    } catch (_) {
      if (mounted) setState(() => _authError = 'Связь с Firebase недоступна. Попробуйте ещё раз.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _buildLogin(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Form(
        key: _authForm,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text('Вход на DevDay', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text('Войдите или создайте аккаунт, чтобы открыть анкету встречи.'),
            const SizedBox(height: 24),
            TextFormField(
              controller: _accountEmail,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Электронная почта', border: OutlineInputBorder()),
              validator: (value) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((value ?? '').trim()) ? null : 'Укажите адрес почты',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Пароль', border: OutlineInputBorder()),
              validator: (value) => (value ?? '').length < 6 ? 'Введите не менее 6 символов' : null,
            ),
            if (_authError != null) ...[
              const SizedBox(height: 12),
              Semantics(liveRegion: true, child: Text(_authError!, style: TextStyle(color: theme.colorScheme.error))),
            ],
            const SizedBox(height: 20),
            FilledButton(onPressed: _submitting ? null : () => _authenticate(createAccount: false), child: Text(_submitting ? 'Подождите…' : 'Войти')),
            OutlinedButton(onPressed: _submitting ? null : () => _authenticate(createAccount: true), child: const Text('Создать аккаунт')),
          ],
        ),
      ),
    );
  }

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _topics = <String>{};
  String? _level;
  String _format = 'Очно';
  double _sessions = 2;
  bool _reminder = true;
  bool _materials = false;

  @override
  void dispose() {
    _sessionExpiry?.cancel();
    _accountEmail.dispose();
    _password.dispose();
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final topics = _topics.isEmpty ? 'Без предпочтений' : _topics.join(', ');
    final reminder = _reminder ? 'Да' : 'Нет';
    final materials = _materials ? 'Да' : 'Нет';
    final answers = [
      'Имя: ${_name.text.trim()}',
      'Почта: ${_email.text.trim()}',
      'Уровень: $_level',
      'Формат: $_format',
      'Секции: ${_sessions.round()}',
      'Темы: $topics',
      'Напоминание: $reminder',
      'Материалы: $materials',
    ];
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ваша заявка на DevDay'),
        content: SingleChildScrollView(child: Text(answers.join('\n'))),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Готово')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_signedInEmail == null) return _buildLogin(context);
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _signOut, child: const Text('Выйти'))),
            Text('Встреча разработчиков', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Как вас зовут?', border: OutlineInputBorder()),
              validator: (value) => (value ?? '').trim().isEmpty ? 'Укажите имя' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Какая у вас почта?', border: OutlineInputBorder()),
              validator: (value) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((value ?? '').trim()) ? null : 'Проверьте адрес почты',
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Какой у вас опыт?', border: OutlineInputBorder()),
              items: ['Начинающий', 'Есть опыт', 'Профессионал'].map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
              onChanged: (value) => _level = value,
              validator: (value) => value == null ? 'Выберите уровень' : null,
            ),
            const SizedBox(height: 20),
            Text('Как будете участвовать?', style: titleStyle),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [ButtonSegment(value: 'Очно', label: Text('Очно')), ButtonSegment(value: 'Онлайн', label: Text('Онлайн'))],
              selected: {_format},
              onSelectionChanged: (value) => setState(() => _format = value.single),
            ),
            const SizedBox(height: 18),
            Text('Сколько секций посетите? ${_sessions.round()}', style: titleStyle),
            Slider(value: _sessions, min: 1, max: 5, divisions: 4, label: _sessions.round().toString(), onChanged: (value) => setState(() => _sessions = value)),
            Text('Какие темы интересны?', style: titleStyle),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [for (final topic in ['Flutter', 'Dart', 'Firebase']) FilterChip(label: Text(topic), selected: _topics.contains(topic), onSelected: (selected) => setState(() { if (selected) { _topics.add(topic); } else { _topics.remove(topic); } }))],
            ),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Прислать напоминание?'), value: _reminder, onChanged: (value) => setState(() => _reminder = value)),
            CheckboxListTile(contentPadding: EdgeInsets.zero, title: const Text('Получить материалы встречи?'), value: _materials, onChanged: (value) => setState(() => _materials = value ?? false)),
            const SizedBox(height: 16),
            FilledButton(onPressed: _submit, child: const Text('Отправить')),
          ],
        ),
      ),
    );
  }
}
