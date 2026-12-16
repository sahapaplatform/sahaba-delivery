#!/usr/bin/env python3
"""يكتب `build/web/version.json` بإثبات النشر (بند §١٥).

الملف اللي Flutter بيولّده فيه `app_name` و`version` و`build_number` و
`package_name` بس — مفيش فيه أي حاجة تربطه بالكوميت اللي اتبنى منه، فأي حد
بيسأل «اللي على اللايف ده كود إيه؟» مكانش يلاقي إجابة. السكربت ده بيسيب
الحقول القديمة زي ما هي وبيضيف:

  git_sha      كوميت اللي اتبنى منه النشر (كامل)
  deployed_at  وقت البناء UTC بصيغة ISO 8601

والووركفلو بيقارن `git_sha` بالكوميت بعد النشر، فأي نشر مش مطابق بيفشل.

الاستخدام: python3 tool/version_json.py <git-sha>
"""

import datetime
import json
import pathlib
import sys

# الحقول اللي Flutter بيكتبها. بنحطها كافتراضي بس لو الملف مش موجود أو ناقص.
DEFAULTS = {
    'app_name': 'courier',
    'version': '1.0.0',
    'build_number': '1',
    'package_name': 'courier',
}


def main() -> int:
    if len(sys.argv) != 2:
        print('الاستخدام: python3 tool/version_json.py <git-sha>', file=sys.stderr)
        return 2

    sha = sys.argv[1].strip()
    if len(sha) < 7:
        print(f'git sha مش صالح: {sha!r}', file=sys.stderr)
        return 2

    path = pathlib.Path('build/web/version.json')
    try:
        data = json.loads(path.read_text(encoding='utf-8'))
    except (OSError, ValueError):
        data = {}
    if not isinstance(data, dict):
        data = {}

    for key, value in DEFAULTS.items():
        data.setdefault(key, value)

    data['git_sha'] = sha
    data['deployed_at'] = (
        datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
    )

    path.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + '\n',
        encoding='utf-8',
    )
    print(path.read_text(encoding='utf-8'), end='')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
