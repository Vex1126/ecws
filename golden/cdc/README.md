# 附录 B/C 黄金用例（JSON）

| 文件 | 说明 |
|------|------|
| `golden/cdc/cases.json` | 全部可自动化用例（`cdc_parse` / `graph_roundtrip` / `validate_cdc`） |
| `../SPEC-cdc-bnf.md` | CDC 形式化 BNF + 正反例（Phase 0.2） |
| `G06.json` | 单条示例（与计划文档模板一致） |
| `G12_extended.txt` | G12 extended 参考串（`cdc_parse_file` 用例） |

运行：

```powershell
$env:EC_EIS_GOLDEN_DIR = '<repo-root>'
$env:EC_EIS_SKIP_PYIMPSPEC = '1'
build-*/bin/eis_golden_json_selftest.exe
```

或：`scripts/run_eis_ci_gate.ps1 -Build`
