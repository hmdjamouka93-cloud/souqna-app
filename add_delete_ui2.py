p = 'lib/screens/profile_screen.dart'
lines = open(p, encoding='utf-8').read().split('\n')

# نلقاو السطر اللي فيه "onPressed: _logout,"
idx = None
for i, line in enumerate(lines):
    if 'onPressed: _logout,' in line:
        idx = i
        break

if idx is None:
    print('ERR: _logout line not found')
    exit(1)

# من بعدو، نلقاو القوس اللي كيسد SizedBox تاع زر الخروج
# نشوفو 20 سطر بعد idx، نلقاو ")," اللي كيسد SizedBox
end_idx = None
depth = 0
for j in range(idx, min(idx + 25, len(lines))):
    if 'SizedBox(' in lines[j]:
        depth = 1
        for k in range(j + 1, min(j + 25, len(lines))):
            if lines[k].count('(') > lines[k].count(')'):
                depth += 1
            if lines[k].count(')') > lines[k].count('('):
                depth -= 1
            # كي نوصلو لصفر ولقينا ")," أو "]," يعني سدينا SizedBox
            if depth <= 0 and (lines[k].strip() == '),' or lines[k].strip() == '],'):
                end_idx = k
                break
        break

if end_idx is None:
    print('ERR: SizedBox end not found')
    exit(1)

# نزيدو الزر بعد end_idx
new_lines = [
    "",
    "                const SizedBox(height: 12),",
    "                SizedBox(",
    "                  height: 52,",
    "                  child: TextButton.icon(",
    "                    onPressed: _deleteAccount,",
    "                    icon: const Icon(Icons.delete_forever, color: Colors.red, size: 20),",
    "                    label: Text(",
    "                      LanguageService.currentLocale.value.languageCode == 'ar'",
    "                        ? 'حذف الحساب نهائياً'",
    "                        : 'Delete Account',",
    "                      style: const TextStyle(",
    "                          color: Colors.red,",
    "                          fontSize: 13,",
    "                          fontWeight: FontWeight.bold,",
    "                          decoration: TextDecoration.underline),",
    "                    ),",
    "                  ),",
    "                ),",
]

lines[end_idx + 1:end_idx + 1] = new_lines
open(p, 'w', encoding='utf-8').write('\n'.join(lines))
print(f'OK - inserted after line {end_idx + 1}')
