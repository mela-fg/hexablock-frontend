import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const SCRIPT_DIR = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(SCRIPT_DIR, '..', '..');

// Flip to true once the 11 legacy AAA test suites in test/ are refactored to Given-When-Then + [SUT]ApiTest.
const ENFORCE_GWT_REPO_WIDE = false;

const SECRET_PATTERNS = [
  new RegExp('-----BEGIN [A-Z ]*' + 'PRIVATE KEY-----'),
  new RegExp('\\b(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{36,}\\b'),
  new RegExp('\\bgithub_pat_[A-Za-z0-9_]{40,}\\b'),
  new RegExp('\\bAKIA[0-9A-Z]{16}\\b'),
];

function walkFiles(dir, extFilter) {
  if (!fs.existsSync(dir)) return [];
  const results = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      results.push(...walkFiles(full, extFilter));
    } else if (!extFilter || extFilter(full)) {
      results.push(full);
    }
  }
  return results;
}

const errors = [];

// 1. Check tracked/staged .env files via git (if git is available).
try {
  const tracked = execFileSync('git', ['-C', REPO_ROOT, 'ls-files'], { encoding: 'utf8' })
    .split(/\r?\n/)
    .filter(Boolean);
  for (const rel of tracked) {
    const base = path.posix.basename(rel.replace(/\\/g, '/'));
    if (base.startsWith('.env') && base !== '.env.example' && base !== '.env.sample' && base !== '.env.template') {
      errors.push(`Forbidden tracked environment file: ${rel}`);
    }
  }
} catch {
  // Ignore if git binary is unavailable in minimal environment.
}

// 2. Scan Dart source and test files for secrets & Clean Architecture boundaries.
const dartFiles = [
  ...walkFiles(path.join(REPO_ROOT, 'lib'), (f) => f.endsWith('.dart')),
  ...walkFiles(path.join(REPO_ROOT, 'test'), (f) => f.endsWith('.dart')),
];

for (const file of dartFiles) {
  const rel = path.relative(REPO_ROOT, file).replace(/\\/g, '/');
  const content = fs.readFileSync(file, 'utf8');

  for (const re of SECRET_PATTERNS) {
    if (re.test(content)) {
      errors.push(`${rel}: potential hardcoded secret matching ${re}`);
    }
  }

  const lines = content.split(/\r?\n/);
  lines.forEach((line, idx) => {
    if (!/^\s*import\s+['"]/.test(line)) return;

    if (rel.startsWith('lib/domain/')) {
      if (
        /package:(flutter|flutter_riverpod|http|shared_preferences)\b/.test(line) ||
        /\/(application|presentation|infrastructure|config)\//.test(line)
      ) {
        errors.push(`${rel}:${idx + 1}: Clean Architecture violation in domain (${line.trim()})`);
      }
    } else if (rel.startsWith('lib/application/')) {
      if (
        /package:(flutter|flutter_riverpod|http|shared_preferences)\b/.test(line) ||
        /\/(presentation|infrastructure|config)\//.test(line)
      ) {
        errors.push(`${rel}:${idx + 1}: Clean Architecture violation in application (${line.trim()})`);
      }
    } else if (rel.startsWith('lib/presentation/')) {
      if (/\/infrastructure\//.test(line)) {
        errors.push(`${rel}:${idx + 1}: Clean Architecture violation in presentation (${line.trim()})`);
      }
    }
  });
}

// 3. Enforce should_[expected_result]_when_[condition] across all *_test.dart files.
const testFiles = walkFiles(path.join(REPO_ROOT, 'test'), (f) => f.endsWith('_test.dart'));
const testCallRegex = /\b(?:test|testWidgets)\s*\(\s*(['"])([\s\S]*?)\1/g;

for (const file of testFiles) {
  const rel = path.relative(REPO_ROOT, file).replace(/\\/g, '/');
  const content = fs.readFileSync(file, 'utf8');

  let match;
  while ((match = testCallRegex.exec(content)) !== null) {
    const testName = match[2];
    if (!testName.startsWith('should_')) {
      errors.push(`${rel}: test name "${testName}" must start with "should_"`);
    }
  }

  if (ENFORCE_GWT_REPO_WIDE && /\/\/\s*(Arrange|Act|Assert)\b/.test(content)) {
    errors.push(`${rel}: legacy AAA comments found; migrate to // Given, // When, // Then + [SUT]ApiTest`);
  }
}

if (errors.length > 0) {
  console.error('HexaBlock Frontend Guardrail Check FAILED:');
  for (const err of errors) {
    console.error(`  - ${err}`);
  }
  process.exit(1);
}

console.log(`HexaBlock Frontend Guardrails OK (${dartFiles.length} Dart files, ${testFiles.length} test suites checked).`);
