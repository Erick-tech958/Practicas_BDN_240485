"""Update the static GitHub Pages schema payload from data/schema.json."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
schema = json.loads((ROOT / "data" / "schema.json").read_text(encoding="utf-8"))

def browser_table(table):
    refs = {}
    for fk in table["foreignKeys"]:
        for col in fk["columns"]:
            refs.setdefault(col, []).append({
                "constraint": fk["name"],
                "table": fk["targetTable"],
                "columns": fk["targetColumns"],
                "onDelete": fk["onDelete"],
                "onUpdate": fk["onUpdate"],
            })
    columns = []
    for ordinal, col in enumerate(table["columns"], 1):
        sql_type = col["type"]
        enum_values = col.get("enumValues", [])
        definition = sql_type
        definition += " NULL" if col["nullable"] else " NOT NULL"
        if col.get("default") is not None:
            definition += " DEFAULT " + str(col["default"])
        if col.get("autoIncrement"):
            definition += " AUTO_INCREMENT"
        checks = col.get("checks", [])
        columns.append({
            "name": col["name"], "sqlType": sql_type, "length": col.get("length"),
            "precision": col.get("precision"), "scale": col.get("scale"),
            "nullable": col["nullable"], "default": col.get("default"),
            "autoIncrement": col.get("autoIncrement", False),
            "primary": col.get("primaryKey", False), "foreign": bool(refs.get(col["name"])),
            "unique": col.get("unique", False),
            "check": checks[0]["expression"] if checks else None,
            "definition": definition, "values": enum_values or None, "ordinal": ordinal,
            "indexes": col.get("indexes", []), "references": refs.get(col["name"], []),
            "technicalDomain": col.get("technicalDomain", sql_type),
            "functionalDomain": col.get("functionalDomain", "Dominio funcional no especificado"),
            "classification": col.get("classification", {}), "enumValues": enum_values,
            "checks": checks,
        })
    indexes = list(table.get("indexes", []))
    if table.get("primaryKey"):
        indexes.insert(0, {"name": "PRIMARY", "unique": True, "primary": True, "columns": table["primaryKey"]})
    fks = [{"name": fk["name"], "columns": fk["columns"], "refTable": fk["targetTable"],
            "refColumns": fk["targetColumns"], "onDelete": fk["onDelete"], "onUpdate": fk["onUpdate"]}
           for fk in table["foreignKeys"]]
    constraints = [f"FOREIGN KEY ({', '.join(fk['columns'])}) REFERENCES {fk['targetTable']}({', '.join(fk['targetColumns'])})" for fk in table["foreignKeys"]]
    return {
        "name": table["name"], "columns": columns, "indexes": indexes, "constraints": constraints,
        "foreignKeys": fks, "rows": table.get("rows", 0), "rowStatus": table.get("countStatus", ""),
        "description": "Entidad del modelo de compra de db_test.", "kind": "relational entity",
        "columnCount": len(columns), "relationCount": len(fks), "formal": table.get("formalNotation", table["name"]),
        "entityType": table.get("entityType", "Fuerte"), "engine": table.get("engine", "InnoDB"),
        "primaryKey": table.get("primaryKey", []),
    }

tables = [browser_table(table) for table in schema["tables"]]
relationships = [{
    "source": rel["fromTable"], "target": rel["toTable"], "columns": rel["fromColumns"],
    "refColumns": rel["toColumns"], "name": rel["name"], "onDelete": rel["onDelete"],
    "onUpdate": rel["onUpdate"], "evidence": "explicit", "cardinality": rel["cardinality"],
    "type": rel["type"], "explicit": True,
} for rel in schema["relations"]]
summary = {
    "tableCount": len(tables), "columnCount": sum(len(t["columns"]) for t in tables),
    "relationshipCount": len(relationships), "explicitRelationships": len(relationships),
    "inferredRelationships": 0, "viewCount": len(schema["objects"]["views"]),
    "triggerCount": len(schema["objects"]["triggers"]), "procedureCount": len(schema["objects"]["procedures"]),
    "functionCount": len(schema["objects"]["functions"]), "totalRows": schema["counts"]["verifiedRows"],
    "countMethod": "Conteos del respaldo base; las tablas añadidas por la migración inician vacías.",
    "tablesWithUnverifiedCounts": [], "indexCount": schema["counts"]["indexes"],
}

for page in (ROOT / "docs" / "index.html", ROOT / "index.html"):
    text = page.read_text(encoding="utf-8")
    text, n_tables = re.subn(r"RF=JSON\.parse\((\"(?:\\.|[^\"\\])*\")\)",
                             "RF=JSON.parse(" + json.dumps(json.dumps(tables, ensure_ascii=False), ensure_ascii=False) + ")",
                             text, count=1)
    text, n_rels = re.subn(r"xF=\[.*?\],wF=", "xF=" + json.dumps(relationships, ensure_ascii=False, separators=(",", ":")) + ",wF=", text, count=1, flags=re.S)
    text, n_summary = re.subn(r"OF=\{.*?\},Se=", "OF=" + json.dumps(summary, ensure_ascii=False, separators=(",", ":")) + ",Se=", text, count=1, flags=re.S)
    if not (n_tables and n_rels and n_summary):
        raise SystemExit(f"No se actualizaron todos los bloques de {page}: tables={n_tables}, relations={n_rels}, summary={n_summary}")
    current_procedures = re.search(r"CF=(\[.*?\]),LF=", text, flags=re.S)
    if current_procedures:
        raw = current_procedures.group(1)
        fixed = []
        in_string = escaped = False
        for char in raw:
            if in_string and char in "\r\n\t":
                fixed.append({"\r": "\\r", "\n": "\\n", "\t": "\\t"}[char])
                continue
            fixed.append(char)
            if in_string:
                if escaped:
                    escaped = False
                elif char == "\\":
                    escaped = True
                elif char == '"':
                    in_string = False
            elif char == '"':
                in_string = True
        procedure_rows = json.loads("".join(fixed))
        procedure_rows = [p for p in procedure_rows if p["name"] != "sp_create_order_from_cart"]
        if "sp_create_order_from_cart" in schema["objects"]["procedures"]:
            procedure_rows.append({"name": "sp_create_order_from_cart", "parameters": "IN p_cart_ID INT UNSIGNED, IN p_user_ID INT UNSIGNED, IN p_address_ID BIGINT UNSIGNED, IN p_fulfillment_method VARCHAR(20), OUT p_order_ID INT UNSIGNED"})
        proc_text = json.dumps(procedure_rows, ensure_ascii=False, separators=(",", ":"))
        text = text[:current_procedures.start(1)] + proc_text + text[current_procedures.end(1):]
    text = text.replace('NF="240485_27.10.26.sql"', 'NF="240485_28.10.26.sql + migración Practica04"')
    text = text.replace('DF="2026-11-09"', 'DF=' + json.dumps(schema["generated"]))
    text = text.replace('</title>  <script', '</title><script')
    text = "\n".join(line.rstrip() for line in text.splitlines()) + "\n"
    page.write_text(text, encoding="utf-8")
    print(f"actualizado {page.relative_to(ROOT)}: {len(tables)} tablas, {len(relationships)} relaciones")

# GitHub Pages serves the Practica04 folder itself; keep the cases page beside
# index.html as well as in Vite's multi-page source directory.
cases_page = ROOT / "docs" / "casos-de-prueba.html"
(ROOT / "casos-de-prueba.html").write_text(cases_page.read_text(encoding="utf-8"), encoding="utf-8")
