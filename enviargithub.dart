import 'dart:io';

// ============================================================
//  enviargithub.dart
//  Agente interactivo para enviar un repositorio a GitHub
//  Uso: dart enviargithub.dart
// ============================================================

void main() async {
  _printBanner();

  // ── 1. URL del repositorio remoto ──────────────────────────
  final String repoUrl = _prompt(
    '🔗 Ingresa el link del repositorio remoto (GitHub URL)',
    required: true,
  );

  // ── 2. Mensaje de commit ───────────────────────────────────
  final String commitMessage = _prompt(
    '📝 Ingresa el mensaje del commit',
    required: true,
  );

  // ── 3. Nombre de la rama ───────────────────────────────────
  final String branch = _prompt(
    '🌿 Ingresa el nombre de la rama [Enter = main]',
    defaultValue: 'main',
  );

  _printSummary(repoUrl: repoUrl, commit: commitMessage, branch: branch);

  // ── Confirmación ───────────────────────────────────────────
  final String confirm = _prompt(
    '¿Deseas continuar? (s/n)',
    defaultValue: 's',
  );

  if (confirm.toLowerCase() != 's' && confirm.toLowerCase() != 'si') {
    _log('⚠️  Operación cancelada por el usuario.', color: _yellow);
    exit(0);
  }

  // ── Ejecución de comandos Git ──────────────────────────────
  await _runGitCommands(
    repoUrl: repoUrl,
    commitMessage: commitMessage,
    branch: branch,
  );
}

// ============================================================
//  Lógica principal de Git
// ============================================================

Future<void> _runGitCommands({
  required String repoUrl,
  required String commitMessage,
  required String branch,
}) async {
  _log('\n🚀 Iniciando proceso de envío a GitHub...', color: _cyan);

  // Paso 1 – git init (si no existe .git)
  await _exec('git', ['init'], step: 'Inicializando repositorio local');

  // Paso 2 – agregar todos los archivos al staging
  await _exec('git', ['add', '.'], step: 'Agregando archivos al staging');

  // Paso 3 – commit
  await _exec(
    'git',
    ['commit', '-m', commitMessage],
    step: 'Creando commit "$commitMessage"',
  );

  // Paso 4 – configurar rama principal
  await _exec(
    'git',
    ['branch', '-M', branch],
    step: 'Configurando rama "$branch"',
    ignoreError: true, // puede fallar si la rama ya existe con ese nombre
  );

  // Paso 5 – agregar o actualizar el remote "origin"
  final bool hasOrigin = await _remoteExists('origin');
  if (hasOrigin) {
    await _exec(
      'git',
      ['remote', 'set-url', 'origin', repoUrl],
      step: 'Actualizando remote "origin"',
    );
  } else {
    await _exec(
      'git',
      ['remote', 'add', 'origin', repoUrl],
      step: 'Agregando remote "origin"',
    );
  }

  // Paso 6 – push al repositorio remoto
  await _exec(
    'git',
    ['push', '-u', 'origin', branch],
    step: 'Enviando código a GitHub ($branch)',
  );

  _log(
    '\n✅ ¡Repositorio enviado exitosamente a GitHub!',
    color: _green,
  );
  _log('   🔗 $repoUrl  →  rama: $branch\n', color: _green);
}

// ============================================================
//  Utilidades de terminal
// ============================================================

/// Muestra un prompt y lee la entrada del usuario.
String _prompt(String question, {String? defaultValue, bool required = false}) {
  while (true) {
    final String hint = defaultValue != null ? ' (default: $defaultValue)' : '';
    stdout.write('\n$_bold$question$hint $_reset→  ');
    final String? input = stdin.readLineSync()?.trim();

    if (input == null || input.isEmpty) {
      if (defaultValue != null) return defaultValue;
      if (required) {
        _log('  ⛔ Este campo es obligatorio. Intenta de nuevo.', color: _red);
        continue;
      }
      return '';
    }
    return input;
  }
}

/// Ejecuta un proceso del sistema y muestra el resultado.
Future<void> _exec(
  String command,
  List<String> args, {
  required String step,
  bool ignoreError = false,
}) async {
  stdout.write('  $_cyan▶ $step...$_reset ');

  final ProcessResult result = await Process.run(command, args);

  if (result.exitCode == 0 || ignoreError) {
    _log('$_green✔$_reset');
    if ((result.stdout as String).trim().isNotEmpty) {
      _log('    ${result.stdout.toString().trim()}', color: _dim);
    }
  } else {
    _log('$_red✘$_reset');
    _log('  ⛔ Error en: $step', color: _red);
    _log('     ${result.stderr.toString().trim()}', color: _red);
    exit(1);
  }
}

/// Verifica si un remote de Git ya existe.
Future<bool> _remoteExists(String remoteName) async {
  final ProcessResult result =
      await Process.run('git', ['remote', 'get-url', remoteName]);
  return result.exitCode == 0;
}

// ============================================================
//  Presentación visual
// ============================================================

void _printBanner() {
  _log('');
  _log('$_cyan╔══════════════════════════════════════════════╗$_reset');
  _log('$_cyan║   🐙  Agente de Envío a GitHub  🐙           ║$_reset');
  _log('$_cyan║      enviargithub.dart  –  Dart CLI          ║$_reset');
  _log('$_cyan╚══════════════════════════════════════════════╝$_reset');
  _log('');
}

void _printSummary({
  required String repoUrl,
  required String commit,
  required String branch,
}) {
  _log('\n$_bold📋 Resumen de la operación:$_reset');
  _log('  🔗 Repositorio : $repoUrl');
  _log('  📝 Commit      : "$commit"');
  _log('  🌿 Rama        : $branch');
}

void _log(String message, {String color = ''}) =>
    stdout.writeln('$color$message$_reset');

// ── Códigos ANSI ──────────────────────────────────────────────
const String _reset  = '\x1B[0m';
const String _bold   = '\x1B[1m';
const String _dim    = '\x1B[2m';
const String _red    = '\x1B[31m';
const String _green  = '\x1B[32m';
const String _yellow = '\x1B[33m';
const String _cyan   = '\x1B[36m';
