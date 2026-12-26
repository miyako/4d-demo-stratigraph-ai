#!/usr/bin/env python3
"""Generate every .4DForm in Project/Sources/Forms.

Object-name prefixes drive theming in cs.Shell.applyTheme(): bg_, side_, card_, navbar_, navt_, stx_,
tx_, mu_, lb_ (list boxes), dd_ (drop-downs), btn_ (buttons), in_ (inputs).
Printed document forms (Doc*) use a fixed palette and never follow the screen theme.
"""
import json
from pathlib import Path

FORMS = Path(__file__).resolve().parents[1] / "Project/Sources/Forms"
CLICK = ["onClick"]


class Page(dict):
    def add(self, name, type_, x, y, w, h, **kw):
        if type_ == "input":
            kw.setdefault("multiline", "yes" if kw.get("wordwrap") == "normal" else "no")
        self[name] = dict(type=type_, left=x, top=y, width=w, height=h, **kw)

    def rect(self, name, x, y, w, h, **kw):
        kw.setdefault("borderRadius", 10)
        self.add(name, "rectangle", x, y, w, h, **kw)

    def text(self, name, x, y, w, h, text, size=13, bold=False, **kw):
        if bold:
            kw["fontWeight"] = "bold"
        self.add(name, "text", x, y, w, h, text=text, fontSize=size, **kw)

    def bound(self, name, x, y, w, h, expr, size=13, bold=False, **kw):
        """Read-only, borderless value bound to the form."""
        if bold:
            kw["fontWeight"] = "bold"
        self.add(name, "input", x, y, w, h, dataSource=expr, fontSize=size, enterable=False, focusable=False,
                 borderStyle="none", hideFocusRing=True, fill="transparent", scrollbarVertical="hidden", **kw)

    def field(self, name, x, y, w, h, expr, hint="text", **kw):
        kw.setdefault("events", ["onDataChange"])
        self.add(name, "input", x, y, w, h, dataSource=expr, dataSourceTypeHint=hint, **kw)

    def button(self, name, x, y, w, h, text, **kw):
        self.add(name, "button", x, y, w, h, text=text, events=CLICK, **kw)

    def drop(self, name, x, y, w, expr):
        self.add(name, "dropdown", x, y, w, 24, dataSource=expr, dataSourceTypeHint="object", events=["onClick", "onDataChange"])

    def list(self, name, x, y, w, h, source, current, cols):
        self.add(name, "listbox", x, y, w, h, listboxType="collection", dataSource=source, currentItemSource=current,
                 selectionMode="single", resizingMode="legacy", rowHeight="24px", scrollbarHorizontal="automatic",
                 borderStyle="none", showHeaders=True, events=["onSelectionChange", "onDoubleClick", "onClick"],
                 columns=[dict(name=f"{name}_c{i}", dataSource=f"This.{key}", width=width, minWidth=20, truncateMode="none",
                               enterable=False, verticalAlign="middle", header=dict(name=f"{name}_h{i}", text=title))
                          for i, (key, title, width) in enumerate(cols)])


def write_form(folder, form):
    d = FORMS / folder
    d.mkdir(parents=True, exist_ok=True)
    (d / "form.4DForm").write_text(json.dumps(form, indent="\t", ensure_ascii=False) + "\n")


def save_doc(name, pages, width, height):
    form = {"$4d": {"version": "1", "kind": "form"}, "width": width, "height": height, "windowTitle": "Stratigraph",
            "destination": "detailScreen", "windowSizingX": "fixed", "windowSizingY": "fixed",
            "rightMargin": 0, "bottomMargin": 0, "menuBar": "Menu Bar #1",
            "pages": [{"objects": {}}] + [{"objects": p} for p in pages],
            # Printed forms need explicit print markers so the print engine sizes each band to the form height.
            "markerHeader": 0, "markerBody": height, "markerBreak": height, "markerFooter": height}
    write_form(name, form)


def doc_style(p):
    for o in p.values():
        o.setdefault("stroke", "#1E2A26")
    return p


# ------------------------------------------------------------------ printed documents (fixed palette)
head = Page()
head.rect("rule", 0, 0, 515, 0, borderRadius=0, stroke="#1E2A26", fill="transparent")
head.bound("title", 0, 8, 515, 26, "Form.title", 18, True, stroke="#1E2A26")
head.bound("number", 0, 40, 300, 16, "Form.number", 11, True, stroke="#1E2A26")
head.bound("meta", 0, 58, 515, 14, "Form.meta", 9, stroke="#66726D")
head.bound("subject", 0, 74, 515, 14, "Form.subject", 10, stroke="#1E2A26")
head.bound("pageLabel", 300, 40, 215, 16, "Form.pageLabel", 9, stroke="#66726D")
save_doc("DocHead", [doc_style(head)], 515, 104)

row = Page()
row.bound("c1", 0, 3, 150, 14, "Form.c1", 9, stroke="#1E2A26")
row.bound("c2", 152, 3, 150, 14, "Form.c2", 9, stroke="#1E2A26")
row.bound("c3", 304, 3, 120, 14, "Form.c3", 9, stroke="#1E2A26")
row.bound("c4", 426, 3, 89, 14, "Form.c4", 9, stroke="#1E2A26")
save_doc("DocRow", [doc_style(row)], 515, 20)

section = Page()
section.rect("band", 0, 4, 515, 20, borderRadius=0, fill="#E9E4DA", stroke="transparent")
section.bound("c1", 6, 8, 505, 14, "Form.c1", 10, True, stroke="#1E2A26")
save_doc("DocSection", [doc_style(section)], 515, 28)

note = Page()
note.bound("c1", 0, 2, 515, 30, "Form.c1", 8, wordwrap="normal", stroke="#66726D")
save_doc("DocNote", [doc_style(note)], 515, 34)

foot = Page()
foot.bound("c1", 0, 4, 300, 12, "Form.docNo", 8, stroke="#66726D")
foot.bound("pageLabel", 300, 4, 215, 12, "Form.pageLabel", 8, stroke="#66726D")
save_doc("DocFoot", [doc_style(foot)], 515, 20)

# ------------------------------------------------------------------ application shell (1280 x 800)
chrome = Page()
chrome.rect("bg_page", 0, 0, 1280, 800, borderRadius=0, sizingX="fixed")
chrome.rect("side_bar", 0, 0, 200, 800, borderRadius=0)
chrome.text("stx_brand", 18, 16, 170, 26, "Stratigraph", 22, True)
chrome.bound("stx_sub", 18, 44, 180, 18, "Form.siteline", 11)
NAV = ["Overview", "Sites", "Contexts", "Finds", "Custody", "Reports", "Settings"]
for i, label in enumerate(NAV, 1):
    y = 80 + (i - 1) * 38
    chrome.rect(f"navbar_{i}", 0, y, 4, 32, borderRadius=0)
    chrome.text(f"navt_{i}", 22, y + 7, 160, 20, label, 14)
    chrome.button(f"nav_{i}", 8, y, 184, 32, "", style="custom", focusable=False)
chrome.button("btn_tour", 16, 372, 168, 28, "Guided walkthrough")
chrome.bound("stx_tourtitle", 12, 410, 176, 40, "Form.tourTitle", 13, True, wordwrap="normal")
chrome.bound("tx_tourtext", 12, 452, 176, 220, "Form.tourText", 12, wordwrap="normal")
chrome.button("btn_tourback", 16, 682, 80, 28, "Back")
chrome.button("btn_tournext", 104, 682, 80, 28, "Next")
chrome.button("btn_tourend", 16, 716, 168, 28, "End walkthrough")
chrome.bound("tx_title", 232, 12, 660, 30, "Form.title", 22, True)
chrome.bound("mu_crumb", 232, 46, 660, 18, "Form.crumb", 12)
chrome.field("in_global", 912, 20, 252, 22, "Form.globalText", placeholder="Search contexts, finds, samples")
chrome.button("btn_global", 1172, 17, 92, 28, "Search")
chrome.bound("tx_status", 232, 772, 1020, 18, "Form.status", 11)

pages = [Page() for _ in range(7)]

# 1 Overview
a = pages[0]
labels = ["Open trenches", "Contexts awaiting sign-off", "Finds registered", "Samples at laboratory"]
for i, label in enumerate(labels):
    x = 232 + i * 258
    a.rect(f"card_k{i+1}", x, 76, 248, 84)
    a.text(f"mu_k{i+1}", x + 14, 86, 220, 18, label, 12)
    a.bound(f"tx_k{i+1}", x + 12, 108, 230, 40, f"Form.tile{i+1}", 26, True)
a.rect("card_work", 232, 176, 660, 586)
a.text("tx_hwork", 248, 188, 600, 20, "Open work and exceptions", 14, True)
a.list("lb_work", 244, 216, 636, 538, "Form.work", "Form.workItem",
       [("kind", "Type", 150), ("reference", "Reference", 150), ("state", "State", 330)])
a.rect("card_side", 910, 176, 354, 586)
a.text("tx_haudit", 926, 188, 320, 20, "Recent activity (audit trail)", 14, True)
a.list("lb_audit", 922, 216, 330, 300, "Form.audit", "Form.auditItem",
       [("at", "When", 150), ("action", "Action", 170)])
a.bound("tx_ext", 926, 528, 322, 218, "Form.extText", 11, multiline="yes", wordwrap="normal")

# 2 Sites
b = pages[1]
b.list("lb_sites", 232, 76, 1032, 150, "Form.sites", "Form.site",
       [("code", "Code", 90), ("name", "Site", 260), ("region", "Region", 240), ("trenchCount", "Trenches", 90), ("geoStatus", "Location (OpenStreetMap)", 352)])
b.list("lb_trenches", 232, 236, 560, 220, "Form.trenches", "Form.trench",
       [("code", "Trench", 110), ("label", "Label", 190), ("status", "Status", 110), ("contextCount", "Contexts", 80), ("sqm", "m²", 70)])
b.rect("card_plan", 808, 236, 456, 220)
b.text("mu_plan", 820, 244, 430, 16, "Site plan (schematic; cell = trench, glyph = status)", 11)
b.bound("tx_plan", 820, 264, 432, 186, "Form.planText", 11, multiline="yes", wordwrap="none", fontName="Menlo")
b.rect("card_siteinfo", 232, 472, 1032, 260)
b.bound("tx_siteinfo", 248, 486, 640, 230, "Form.siteInfo", 12, multiline="yes", wordwrap="normal")
b.button("btn_geocode", 912, 486, 330, 28, "Locate site (OpenStreetMap, cached)")
b.bound("tx_geomsg", 912, 524, 330, 200, "Form.geoMessage", 11, multiline="yes", wordwrap="normal")

# 3 Contexts
c = pages[2]
c.list("lb_contexts", 232, 76, 620, 300, "Form.contexts", "Form.context",
       [("code", "Context", 110), ("kind", "Kind", 100), ("depth", "Depth m", 80), ("status", "Status", 120), ("trench", "Trench", 120), ("revision", "Rev", 50)])
c.rect("card_ctxinfo", 232, 388, 620, 372)
c.bound("tx_ctxinfo", 248, 402, 590, 150, "Form.contextInfo", 12, multiline="yes", wordwrap="normal")
c.bound("tx_ctxrel", 248, 556, 590, 196, "Form.contextRelations", 11, multiline="yes", wordwrap="normal")
c.button("btn_signoff", 868, 76, 396, 28, "Sign off selected context (locks its description)")
c.button("btn_addrel", 868, 112, 396, 28, "Add 'selected is above lower context' relation")
c.drop("dd_relLower", 868, 146, 396, "Form.ddRelLower")
c.text("mu_newctx", 868, 184, 396, 18, "Record a new context in the selected trench", 12, True)
c.drop("dd_ctxTrench", 868, 206, 396, "Form.ddCtxTrench")
c.field("in_ctxCode", 868, 236, 190, 22, "Form.ctxCode", placeholder="code, e.g. SU-215")
c.drop("dd_ctxKind", 1070, 236, 194, "Form.ddCtxKind")
c.field("in_ctxDepth", 868, 266, 120, 22, "Form.ctxDepth", hint="number", placeholder="depth m")
c.field("in_ctxDesc", 868, 296, 396, 60, "Form.ctxDesc", placeholder="description (field record)", multiline="yes", wordwrap="normal")
c.button("btn_recordctx", 868, 364, 396, 28, "Record context")
c.field("in_ctxReason", 868, 400, 396, 22, "Form.ctxReason", placeholder="reason for a revision of a signed-off description")
c.button("btn_revise", 868, 430, 396, 28, "Revise description of selected context")
c.bound("tx_ctxmsg", 868, 470, 396, 290, "Form.contextMessage", 11, multiline="yes", wordwrap="normal")

# 4 Finds
d = pages[3]
d.field("in_findSearch", 232, 76, 260, 22, "Form.findSearch", placeholder="code, material, description or taxon")
d.drop("dd_findCategory", 506, 76, 180, "Form.ddFindCategory")
d.button("btn_findSearch", 698, 74, 90, 26, "Search")
d.list("lb_finds", 232, 110, 556, 300, "Form.finds", "Form.find",
       [("code", "Find", 100), ("category", "Category", 110), ("material", "Material", 110), ("context", "Context", 90), ("status", "Status", 110)])
d.rect("card_finfo", 808, 110, 456, 300)
d.bound("tx_findinfo", 824, 122, 424, 276, "Form.findInfo", 12, multiline="yes", wordwrap="normal")
d.rect("card_fnew", 232, 424, 1032, 336)
d.text("mu_fnew", 248, 436, 700, 18, "Register a find in a recorded context", 13, True)
d.drop("dd_fContext", 248, 464, 300, "Form.ddFContext")
d.drop("dd_fResearcher", 564, 464, 240, "Form.ddFResearcher")
d.field("in_fCode", 820, 464, 200, 22, "Form.fCode", placeholder="find number, e.g. F-2026-0100")
d.field("in_fMaterial", 248, 500, 200, 22, "Form.fMaterial", placeholder="material")
d.drop("dd_fCategory", 464, 500, 200, "Form.ddFCategory")
d.field("in_fWeight", 680, 500, 120, 22, "Form.fWeight", hint="number", placeholder="weight g")
d.field("in_fTaxon", 248, 536, 300, 22, "Form.fTaxon", placeholder="taxon name (for GBIF match)")
d.field("in_fDesc", 564, 536, 456, 22, "Form.fDesc", placeholder="description")
d.button("btn_register", 248, 580, 260, 28, "Register find")
d.button("btn_gbif", 524, 580, 220, 28, "Match taxon (GBIF)")
d.button("btn_crossref", 760, 580, 240, 28, "Search literature (Crossref)")
d.list("lb_refs", 248, 620, 1000, 124, "Form.references", "Form.reference",
       [("source", "Source", 140), ("title", "Title", 560), ("year", "Year", 70), ("retrievedAt", "Retrieved", 230)])
d.bound("tx_fmsg", 1036, 580, 220, 28, "Form.findMessage", 10, wordwrap="normal")

# 5 Custody
e = pages[4]
e.list("lb_samples", 232, 76, 620, 260, "Form.samples", "Form.sample",
       [("sampleNo", "Sample", 110), ("kind", "Kind", 120), ("status", "Status", 120), ("holder", "Holder", 170), ("context", "Context", 90)])
e.list("lb_custody", 232, 350, 620, 300, "Form.custody", "Form.custodyEvent",
       [("seq", "No", 50), ("action", "Action", 110), ("from", "From", 150), ("to", "To", 150), ("location", "Location", 110), ("at", "When", 50)])
e.rect("card_sinfo", 868, 76, 396, 200)
e.bound("tx_sinfo", 884, 88, 364, 180, "Form.sampleInfo", 12, multiline="yes", wordwrap="normal")
e.text("mu_tr", 868, 288, 396, 18, "Transfer custody of the selected sample", 12, True)
e.drop("dd_toResearcher", 868, 310, 396, "Form.ddToResearcher")
e.drop("dd_custLocation", 868, 342, 396, "Form.ddCustLocation")
e.field("in_custNote", 868, 374, 396, 22, "Form.custNote", placeholder="note on the transfer")
e.button("btn_transfer", 868, 406, 190, 28, "Transfer custody")
e.button("btn_analyse", 1074, 406, 190, 28, "Record analysis")
e.button("btn_return", 868, 440, 190, 28, "Return sample to archive")
e.bound("tx_custmsg", 868, 478, 396, 194, "Form.custodyMessage", 11, multiline="yes", wordwrap="normal")
e.bound("tx_chain", 232, 660, 1032, 100, "Form.chainText", 10, multiline="yes", wordwrap="normal")

# 6 Reports
f = pages[5]
f.list("lb_reports", 232, 76, 1032, 250, "Form.reports", "Form.report",
       [("docNo", "Number", 140), ("kind", "Kind", 230), ("site", "Site", 170), ("version", "Version", 80), ("issuedAt", "Issued", 200), ("hash", "SHA-256", 212)])
f.drop("dd_reportKind", 232, 344, 300, "Form.ddReportKind")
f.drop("dd_reportSite", 548, 344, 300, "Form.ddReportSite")
f.button("btn_issue", 864, 342, 200, 28, "Issue document")
f.button("btn_pdf", 1074, 342, 190, 28, "Export selected to PDF")
f.rect("card_rinfo", 232, 384, 640, 372)
f.bound("tx_rinfo", 248, 398, 606, 346, "Form.reportInfo", 12, multiline="yes", wordwrap="normal")
f.bound("tx_rmsg", 892, 384, 372, 372, "Form.reportMessage", 12, multiline="yes", wordwrap="normal")

# 7 Settings
g = pages[6]
g.text("mu_theme", 232, 76, 260, 18, "Appearance", 12)
g.drop("dd_theme", 232, 96, 240, "Form.ddTheme")
g.text("mu_landing", 232, 132, 260, 18, "Start page", 12)
g.drop("dd_landing", 232, 152, 240, "Form.ddLanding")
g.button("btn_savesettings", 232, 196, 180, 28, "Save preferences")
g.bound("tx_setmsg", 232, 232, 640, 36, "Form.settingsMessage", 12, multiline="yes", wordwrap="normal")
g.rect("card_about", 232, 290, 1032, 438)
g.bound("tx_about", 248, 306, 1000, 400, "Form.aboutText", 12, multiline="yes", wordwrap="normal")

shell_pages = [chrome] + pages
shell_form = {"$4d": {"version": "1", "kind": "form"}, "width": 1280, "height": 800, "windowTitle": "Stratigraph",
              "destination": "detailScreen", "windowSizingX": "fixed", "windowSizingY": "fixed",
              "rightMargin": 0, "bottomMargin": 0, "menuBar": "Menu Bar #1", "method": "method.4dm",
              "events": ["onLoad", "onUnload", "onClick", "onDoubleClick", "onSelectionChange", "onDataChange", "onCloseBox", "onTimer"],
              "pages": [{"objects": o} for o in shell_pages]}
write_form("Shell", shell_form)
(FORMS / "Shell" / "method.4dm").write_text("Form.onFormEvent(FORM Event)\n")
print("forms written")
