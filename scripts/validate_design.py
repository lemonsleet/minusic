from __future__ import annotations

import json
import re
import sys
from pathlib import Path
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parents[1]
DESIGN = ROOT / "docs" / "design"
errors: list[str] = []

def require(condition: bool, message: str) -> None:
    if not condition:
        errors.append(message)

def text(path: Path) -> str:
    if not path.is_file():
        errors.append(f"missing file: {path.relative_to(ROOT)}")
        return ""
    return path.read_text(encoding="utf-8")

for rel in [
    "docs/design/DESIGN.md", "docs/design/PAGES.md", "docs/design/FLOWS.md",
    "docs/design/UX.md", "docs/design/MOTION.md", "docs/design/A11Y.md",
    "docs/design/IMPLEMENTATION-HANDOFF.md", "docs/design/tokens.json",
    "docs/design/tokens.css", "docs/design/prototype.html",
]:
    require((ROOT / rel).is_file(), f"required deliverable absent: {rel}")

json_path = DESIGN / "tokens.json"
if json_path.is_file():
    try:
        tokens = json.loads(json_path.read_text(encoding="utf-8"))
        serialized = json.dumps(tokens, ensure_ascii=False)
        for value in ["#F4F6F7", "#FFFFFF", "#172027", "#66727A", "#E4E9EC", "#206864", "#B4483C", "#9D2933", "#A45507", "#89660D", "#4F6B45", "#065279", "#5F4B8B", "#101418"]:
            require(value in serialized, f"missing approved token value: {value}")
        for legacy in ["dark mode", "Righteous", "Poppins", "#1E1B4B", "#22C55E"]:
            require(legacy not in serialized, f"legacy token remains: {legacy}")
    except (json.JSONDecodeError, UnicodeDecodeError) as exc:
        errors.append(f"invalid tokens.json: {exc}")

def contrast(hex_a: str, hex_b: str) -> float:
    def luminance(value: str) -> float:
        channels = [int(value[i:i + 2], 16) / 255 for i in (1, 3, 5)]
        linear = [c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in channels]
        return .2126 * linear[0] + .7152 * linear[1] + .0722 * linear[2]
    high, low = sorted([luminance(hex_a), luminance(hex_b)], reverse=True)
    return (high + .05) / (low + .05)

for background in ["#FFFFFF", "#F4F6F7"]:
    require(contrast("#206864", background) >= 4.5, f"accent contrast below 4.5 on {background}")
for main in ["#9D2933", "#A45507", "#89660D", "#4F6B45", "#206864", "#065279", "#5F4B8B"]:
    require(contrast(main, "#FFFFFF") >= 4.5, f"palette main white-text contrast below 4.5: {main}")

css = text(DESIGN / "tokens.css")
for value in ["#F4F6F7", "#172027", "#66727A", "#206864", "#9D2933", "#5F4B8B"]:
    require(value in css, f"prototype CSS does not mirror token: {value}")

pages = text(DESIGN / "PAGES.md")
page_ids = [
    "PAGE-ONBOARDING", "PAGE-LIBRARY", "PAGE-ARTISTS", "PAGE-ARTIST-DETAIL",
    "PAGE-SEARCH", "PAGE-MINE",
    "PAGE-FAVORITES", "PAGE-RECENT", "PAGE-PLAYLIST-DETAIL",
    "PAGE-PLAYER", "PAGE-TRACK-INFO", "PAGE-SETTINGS", "PAGE-SOURCES",
    "PAGE-BACKUP", "PAGE-RESTORE",
    "PAGE-ALBUMS", "PAGE-ALBUM-DETAIL", "PAGE-APPEARANCE", "PAGE-PLAYBACK",
]
for page_id in page_ids:
    require(page_id in pages, f"missing P0 page contract: {page_id}")
for forbidden in ["PAGE-LYRICS", "PAGE-QUEUE", "PAGE-M3U", "PAGE-GENRES", "PAGE-GENRE-DETAIL", "PAGE-TAG-GENRES", "PAGE-TAG-GENRE-DETAIL", "PAGE-PLAYLISTS"]:
    require(forbidden not in pages, f"deferred page exposed in PAGES: {forbidden}")
for required in ["360", "480", "2.0", "整包替换", "歌单列表区", "新建第一个歌单", "歌单内搜索", "下一首播放", "添加到队列"]:
    require(required in pages, f"missing approved page behavior: {required}")

design = text(DESIGN / "DESIGN.md")
for required in ["204dp", "58dp", "72dp", "60dp", "66×52dp", "620ms", "56dp", "3dp", "朱弦", "青玉案", "紫竹调", "节奏融合", "自然衔接"]:
    require(required in design, f"missing compact navigation dimension: {required}")
require("液态玻璃水波纹圆环" in design, "v1.14 player liquid-glass ripple ring contract missing in DESIGN")
require((DESIGN / "v1.14-player-liquid-glass-ring-spec.md").is_file(), "missing v1.14 liquid-glass ring spec doc")
require("液态玻璃水波纹圆环" in pages, "v1.14 player liquid-glass ripple ring contract missing in PAGES")
require("播放页只保留一颗 56dp 播放/暂停按钮" in pages, "player must keep one 56dp play/pause button")
require("四个切歌与模式按钮与播放暂停按钮平行且无背景" in pages, "player transport four buttons parallel and borderless")
require("无当前曲目时点击小唱片直接起播全部音乐" in pages, "cold mini disc plays all music directly")
require("Tab 栏只在首页与我的页显示" in pages, "tab bar visibility contract missing")
require("所有 `/settings/*` 设置页均不显示小唱片" in pages, "small disc visibility contract missing")
require("系统媒体控制（有线/蓝牙耳机、通知栏、锁屏的播放/暂停、上一曲、下一曲）同样走当前队列与播放模式" in pages, "system media control skip contract missing")
v5_playback = (ROOT / "docs/design/v5/Minusic.html").read_text(encoding="utf-8")
transition_options = v5_playback.split("function transitionOptions()", 1)[-1].split("function transitionList()", 1)[0]
require(re.findall(r"id:'([^']+)',name:'([^']+)'", transition_options) == [
    ("off", "关闭"), ("gapless", "无缝播放"), ("crossfade", "淡入淡出")
], "V5 transition options or order changed")
require('pbTransition="gapless"' in v5_playback and
        'pbTransition==="crossfade"?slider("过渡时长","trans",pbTransSec,1,10,0.5' in v5_playback,
        "V5 gapless default or crossfade duration contract missing")
require("三项全部可选中并持久化" in pages, "playback transition full UI contract missing")
require("灰显禁用且不展示地址/令牌入口" not in pages and "灰显禁用+待接入角标" not in pages, "retired greyed-out playback UI remains in PAGES")
for required in ["启动即请求", "顺序播放 → 随机播放 → 列表循环 → 单曲循环", "外观 → 本地备份与恢复 → 关于与第三方许可"]:
    require(required in design, f"missing density/startup/settings contract: {required}")
for forbidden in ["| Snackbar |", "提供“前进 10 秒 / 后退 10 秒”按钮", "循环在关闭/列表循环/单曲循环间切换"]:
    require(forbidden not in design, f"retired playback/feedback contract remains in DESIGN: {forbidden}")
    require(forbidden not in pages, f"retired playback/feedback contract remains in PAGES: {forbidden}")

motion = text(DESIGN / "MOTION.md")
require("液态玻璃水波纹圆环" in motion, "v1.14 player liquid-glass ripple ring motion missing in MOTION")
for required in ["140ms", "160ms", "260ms", "16dp", "100ms"]:
    require(required in motion, f"missing persistent player navigation motion value: {required}")
require("当前封面共享元素扩展" not in motion, "legacy moving-cover transition remains in MOTION")
require("24 秒" in motion, "missing continuous slow disc rotation")

flows = text(DESIGN / "FLOWS.md")
require("启动即请求系统权限" in flows, "startup must request system permission before onboarding")
for flow_id in ["FLOW-ONBOARDING", "FLOW-SEARCH", "FLOW-ORGANIZE", "FLOW-RECONNECT", "FLOW-BACKUP"]:
    require(flow_id in flows, f"missing flow: {flow_id}")
for page_id in ["PAGE-ONBOARDING", "PAGE-SEARCH", "PAGE-PLAYLIST-DETAIL", "PAGE-SOURCES", "PAGE-RESTORE"]:
    require(page_id in flows, f"flow does not reference {page_id}")

prototype = text(DESIGN / "prototype.html")
for screen in ["onboarding", "library", "artists", "albums", "search", "mine", "favorites", "recent", "playlist-detail", "player", "track-info", "settings", "appearance", "playback", "sources", "backup", "restore"]:
    require(f'data-screen="{screen}"' in prototype, f"prototype missing screen: {screen}")
for flow_id in ["onboarding", "search", "organize", "reconnect", "backup"]:
    require(f'data-flow="{flow_id}"' in prototype, f"prototype missing flow: {flow_id}")
for required in ["视觉交互演示", "不执行真实音频、文件或备份操作"]:
    require(required in prototype, f"prototype disclosure absent: {required}")
for required in ["fail-safety", "fail-replace", "还没有歌单", "新建第一个歌单", "playlist-section", "playlist-top", "设置 / 当前"]:
    require(required in prototype, f"prototype regression absent: {required}")
require("function top(" not in prototype, "global top function can prevent prototype startup")
# v1.13: categories/genres removed, playlists embedded in Mine.
for retired in ['data-screen="genres"', 'data-screen="playlists"', "genreCount", "分类变更预览", "手动分类 / 当前"]:
    require(retired not in prototype, f"retired category/genre prototype surface remains: {retired}")
for required in [
    "width:204px", "height:58px", "border-radius:29px", "grid-template-columns:72px 60px 72px", "navActiveBg", "width:66px;height:52px", "scale(1.42,0.52)", "duration:620", "朱弦", "杏花天", "黄莺儿", "绿腰", "青玉案", "沧浪", "紫竹调", "节奏融合", "自然衔接", "唱片底噪",
    "liquidCanvas", "OrbGlassRenderer", "rippleGlass", "data-ring-toggle", "glass-stage", "player-liquid",
    "width:56px", "top:-17px", "bottom:12px", 'id="discBtn"',
    "if(!navEl)buildNav()", 'setAttribute("data-action","play")',
    "discEl.disabled=loading||unavailable", 'value="no-cover"', "if(entering||leaving)",
    'id="navLeft"', 'id="navRight"', "animation:spin 24s linear infinite",
    'data-action="player-more"', "function feedbackBlock(",
    ".nav-slot.transport-icon", 'data-action="playback-mode"', "permissionState", "MODES", "disc-progress-val", "detailSearchInput", "data-fade-switch", "artist-grid", "album-grid", "dh-avatar", "dh-cover", "da-selectall", "detail-floatbar", "data-detail-confirm", "加入播放列表", "取消全选", "dh-tile", "歌单 ·", "取消收藏", "te-cover", "te-badge", "te-save", "lyric-sheet", "保存修改",
]:
    require(required in prototype, f"persistent navigation prototype regression: {required}")

for retired in ["青瓷", "森屿", "藤紫", "多语言", "繁體"]:
    require(retired not in prototype, f"retired 2026-12-29 prototype surface remains: {retired}")
# v1.12.0 overlay toast/dialog contract (approved 2026-12-27)
for retired_copy in ["全应用不使用 Toast 或 Snackbar", "全应用使用内嵌反馈不用 Snackbar"]:
    require(retired_copy not in design and retired_copy not in pages, f"retired zero-toast rule remains in design docs: {retired_copy}")
for ov_doc_required in ["124dp", "320dp", "24dp", "顶部", "底部消息 Toast", "5s 自动关闭"]:
    require(ov_doc_required in design, f"missing v1.12.0 overlay rule in DESIGN: {ov_doc_required}")
for ov_required in [
    "id=\"toastLayer\"", "function pushImportantAlert(", "function pushMessageToast(", "function dialogHtml(",
    "function toastBottomPx()", "top:88px", "bottom:${toastBottomPx()}px", "--toast-msg-bg:#FFFFFF", "--toast-msg-bg:#24323B",
    "--dlg-surface:#1C252B", "data-overlay-demo=\"dlg-confirm-delete\"", "data-overlay-demo=\"dlg-new-playlist\"",
    "data-overlay-demo=\"dlg-restore-summary\"", "closeOverlaySafe", "width:320px", "border-radius:24px",
]:
    require(ov_required in prototype, f"missing v1.12.0 overlay prototype contract: {ov_required}")
require((ROOT / "docs/superpowers/specs/2026-12-27-toast-dialog-system-design.md").is_file(), "missing v1.12.0 overlay spec doc")
for p0_sync in ["function onMiniDiscTap(", "top:88px", "m6 9 6 6 6-6", "grid-template-columns:repeat(4,minmax(0,1fr))", "flex:0 0 96px"]:
    require(p0_sync in prototype, f"missing 2026-12-30 P0 UX prototype contract: {p0_sync}")
for p0_pages in ["左上角显示 `Minusic`", "设置入口移至「我的」", "搜索框与等宽文字标签栏吸顶", "首页点搜索无页面切换动画", "不显示时长秒数", "音乐来源页不显示小唱片", "未知系统语言回退英文"]:
    require(p0_pages in pages, f"missing 2026-12-30 P0 UX PAGES contract: {p0_pages}")

for forbidden in ["class=\"snackbar\"", "seek-back", "seek-forward", "class=\"controls\"", "class=\"seek-alt\"", "class=\"secondary-actions\"", ".controls{", ".seek-alt{", ".secondary-actions{", "shell.inert=inPlayer"]:
    require(forbidden not in prototype, f"retired prototype structure remains: {forbidden}")
require('data-action="shuffle"' not in prototype and 'data-action="repeat"' not in prototype, "separate shuffle/repeat controls remain")
require('data-go="sources"' not in prototype.split('case "settings"')[1].split('case "sources"')[0], "settings still exposes Sources entry")
require("过滤 30 秒以下" not in prototype, "30-second setting remains in prototype")

documented_flows = {}
for match in re.finditer(r"^## (FLOW-[A-Z]+)[^\n]*\n(.*?)(?=^## |\Z)", flows, re.MULTILINE | re.DOTALL):
    documented_flows[match.group(1).removeprefix("FLOW-").lower()] = len(re.findall(r"^\| \d+ \|", match.group(2), re.MULTILINE))
prototype_flows = {}
for match in re.finditer(r"(\w+):\{title:.*?steps:\[(.*?)\]\}", prototype, re.DOTALL):
    prototype_flows[match.group(1)] = len(re.findall(r'\["[a-z-]+",', match.group(2)))
for flow_id, count in documented_flows.items():
    require(prototype_flows.get(flow_id) == count, f"flow step mismatch: {flow_id} docs={count} prototype={prototype_flows.get(flow_id)}")

core_docs = [
    DESIGN / name for name in [
        "DESIGN.md", "PAGES.md", "FLOWS.md", "UX.md", "MOTION.md", "A11Y.md",
        "IMPLEMENTATION-HANDOFF.md", "approved.md",
    ] if (DESIGN / name).is_file()
]
core_docs += [ROOT / rel for rel in [
    "docs/product/PRD.md", "docs/product/ROADMAP.md", "docs/product/REQUIREMENTS.yaml",
    "docs/INDEX.md", "docs/HANDOFF.md",
]]
link_re = re.compile(r"\[[^]]*\]\(<?([^)>]+?)>?\)")
v5 = DESIGN / "v5"
core_docs.append(v5 / "README.md")
gallery = text(v5 / "index.html")
targets = re.findall(r'(?:src|href)="([^"]+)"', gallery)
routes = {url for url in targets if url.startswith("Minusic.html#")}
require(len(routes) == 69, f"expected 69 unique V5 routes, found {len(routes)}")
assets = {unquote(url.split("#", 1)[0]) for url in targets if not url.startswith("#")}
require(len({a for a in assets if a.startswith("verified/")}) == 73, "expected 73 V5 screenshots")
for asset in assets | {"Minusic.html", "Minusic-motion.mp4", "core.png", "cover-sources.txt"}:
    path = v5 / asset
    require(path.is_file() and path.stat().st_size > 0, f"missing or empty V5 file: {asset}")

for doc in core_docs:
    body = text(doc)
    for target in link_re.findall(body):
        if target.startswith(("http://", "https://", "mailto:", "#", "data:")):
            continue
        target = target.split("#", 1)[0].strip()
        if not target:
            continue
        require((doc.parent / target).resolve().exists(), f"broken link in {doc.name}: {target}")

requirements_text = text(ROOT / "docs/product/REQUIREMENTS.yaml")
req_blocks = re.split(r"^  - id: ", requirements_text, flags=re.MULTILINE)[1:]
seen_req_ids: set[str] = set()
parsed_reqs: dict[str, dict[str, str]] = {}
for block in req_blocks:
    lines = block.splitlines()
    req_id = lines[0].strip()
    require(req_id not in seen_req_ids, f"duplicate requirement id: {req_id}")
    seen_req_ids.add(req_id)
    keys: list[str] = []
    values: dict[str, str] = {}
    for line in lines[1:]:
        m = re.match(r"^    ([a-z_]+):\s*(.*)$", line)
        if m:
            key, value = m.group(1), m.group(2).strip()
            require(key not in keys, f"duplicate YAML key '{key}' in requirement {req_id}")
            keys.append(key)
            values[key] = value
    for required_key in ("title", "priority", "status"):
        require(required_key in values, f"requirement {req_id} missing {required_key}")
    parsed_reqs[req_id] = values

for p0_id in ("REQ-005", "REQ-007", "REQ-016"):
    require(parsed_reqs.get(p0_id, {}).get("priority") == "P0", f"{p0_id} must parse as P0")
    require(parsed_reqs.get(p0_id, {}).get("status") == "approved", f"{p0_id} must parse as approved")

if errors:
    print(f"DESIGN VALIDATION FAILED: {len(errors)} issue(s)")
    for error in errors:
        print(f"- {error}")
    sys.exit(1)
print("DESIGN VALIDATION PASSED: tokens, pages, flows, prototype and links are consistent")
