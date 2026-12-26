#!/usr/bin/env python3
"""Generate Project/Sources/catalog.4DCatalog from a compact schema description.

Field spec: name:type  types: i=longint b=bool r=real d=date aN=alpha(N) t=text.
"name>Target/relation/inverse" is a foreign key (many-to-one); a "?>" marks an optional key.
Derived quantities (context counts, holder history, document totals) are NOT stored; see docs/DOMAIN.md.
The few stored derivations (sample holder, context status) are maintained only by the services, inside transactions.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCHEMA = """
Site code:a12 name:a120 region:a80 country:a2 lat:r lon:r status:a16 geoSource:a200 geoRetrievedAt:a32
Trench siteID>Site/site/trenches code:a16 label:a80 status:a16 openedDate:d sqm:r
Context trenchID>Trench/trench/contexts code:a20 kind:a16 depth:r description:t status:a16 revision:i recordedAt:a32 signedOffAt:a32
Researcher code:a12 name:a80 role:a40 institution:a120
Find contextID>Context/context/finds code:a20 category:a40 material:a40 description:t taxonName:a120 gbifKey:i weightG:r status:a16 registeredAt:a32 registeredByID>Researcher/registeredBy/registrations
Reference findID>Find/find/references source:a40 externalId:a200 title:a300 year:i retrievedAt:a32
Sample contextID>Context/context/samples sampleNo:a20 kind:a24 status:a16 holderID>Researcher/holder/heldSamples weightG:r collectedAt:a32
CustodyEvent sampleID>Sample/sample/custody seq:i action:a16 fromID?>Researcher/fromHolder/transfersFrom toID?>Researcher/toHolder/transfersTo location:a120 at:a32 requestKey:a64 note:t
ContextRelation upperID>Context/upper/relationsAsUpper lowerID>Context/lower/relationsAsLower recordedAt:a32
Report docNo:a24 kind:a32 siteID>Site/site/reports subject:a24 version:i issuedAt:a32 contentHash:a64 payload:t
Counter key:a32 value:i
AuditEvent entity:a24 entityRef:a40 action:a32 detail:t at:a32
ApiCache cacheKey:a200 source:a200 retrievedAt:a32 fetchedSec:i body:t
"""
UNIQUE = {("Site", "code"), ("Trench", "code"), ("Context", "code"), ("Researcher", "code"), ("Find", "code"),
          ("Sample", "sampleNo"), ("Report", "docNo"), ("Counter", "key"), ("ApiCache", "cacheKey")}
INDEXED = {"status", "fetchedSec", "openedDate", "kind", "action", "requestKey", "seq", "category", "at", "subject"}
TYPES = {"i": 4, "b": 1, "r": 6, "d": 8, "t": 14}

tables = []
for tid, line in enumerate(SCHEMA.strip().splitlines(), 1):
    name, *specs = line.split()
    fields = [("ID", "i", None, False)]
    for s in specs:
        if ">" in s:
            optional = "?>" in s
            f, target = s.replace("?", "").split(">")
            fields.append((f, "i", target.split("/"), optional))
        else:
            f, t = s.split(":")
            fields.append((f, t, None, False))
    tables.append((tid, name, fields))

tu = lambda t: f"A{t:03d}" + "0" * 28
fu = lambda t, f: f"F{t:03d}{f:04d}" + "0" * 24
x = ['<?xml version="1.0" encoding="UTF-8"?>',
     '<!DOCTYPE base SYSTEM "http://www.4d.com/dtd/2007/base.dtd" >',
     '<base name="Stratigraph" uuid="B' + "0" * 31 + '" collation_locale="en-gb">',
     '  <schema name="DEFAULT_SCHEMA"/>']
for tid, name, fields in tables:
    x.append(f'  <table name="{name}" uuid="{tu(tid)}" id="{tid}">')
    for fid, (f, t, fk, optional) in enumerate(fields, 1):
        a = f'    <field name="{f}" uuid="{fu(tid, fid)}" type="{10 if t[0] == "a" else TYPES[t]}"'
        if t[0] == "a":
            a += f' limiting_length="{t[1:]}"'
        if f == "ID":
            a += ' unique="true" autosequence="true" not_null="true"'
        else:
            if (name, f) in UNIQUE:
                a += ' unique="true"'
            if not optional:
                a += ' never_null="true"'
        x.append(a + f' id="{fid}"/>')
    x.append(f'    <primary_key field_name="ID" field_uuid="{fu(tid, 1)}"/>\n  </table>')
ids = {n: t for t, n, _ in tables}
ref = lambda t, f, fn, tn: f'<field_ref uuid="{fu(t, f)}" name="{fn}"><table_ref uuid="{tu(t)}" name="{tn}"/></field_ref>'
rel = 0
for tid, name, fields in tables:
    for fid, (f, t, fk, optional) in enumerate(fields, 1):
        if fk:
            rel += 1
            target, n1, n2 = fk
            x.append(f'  <relation name_Nto1="{n1}" name_1toN="{n2}" uuid="D{rel:03d}' + "0" * 28 +
                     '" auto_load_Nto1="false" auto_load_1toN="false" integrity="reject" state="1">')
            x.append(f'    <related_field kind="source">{ref(tid, fid, f, name)}</related_field>')
            x.append(f'    <related_field kind="destination">{ref(ids[target], 1, "ID", target)}</related_field>\n  </relation>')
for tid, name, fields in tables:
    for fid, (f, t, fk, optional) in enumerate(fields, 1):
        if f == "ID" or fk or (name, f) in UNIQUE or f in INDEXED:
            uq = "true" if (f == "ID" or (name, f) in UNIQUE) else "false"
            x.append(f'  <index kind="regular" unique_keys="{uq}" uuid="C{tid:03d}{fid:04d}' + "0" * 24 + f'" type="{3 if fk else 7}">{ref(tid, fid, f, name)}</index>')
x += ['  <base_extra>', '    <journal_file journal_file_enabled="false"/>', '  </base_extra>', '</base>']
(ROOT / "Project/Sources/catalog.4DCatalog").write_text("\n".join(x) + "\n")
print(len(tables), "tables", rel, "relations")
