"""Offline browser checks for the approved V5 design. Requires Playwright and Chromium."""

import os
from pathlib import Path
from urllib.parse import quote

from playwright.sync_api import Page, sync_playwright

V5 = Path(__file__).resolve().parents[1] / "docs" / "design" / "v5"


def check_gallery(page: Page) -> None:
    page.goto((V5 / "index.html").as_uri())
    urls = page.locator('a[href*="Minusic.html#"]').evaluate_all("links => links.map(a => a.href)")
    assert len(set(urls)) == 69, len(set(urls))
    for url in urls:
        page.goto("about:blank")
        page.goto(url)
        assert page.evaluate("""() => {
            const name = decodeURIComponent(location.hash.slice(1))
            return current === (extras[name]?.[0] || name) && !phone.innerText.includes('undefined')
        }"""), url
    print("69 offline gallery routes passed")


def show(page: Page, screen: str) -> None:
    page.goto("about:blank")
    page.goto((V5 / "Minusic.html").as_uri() + "#" + quote(screen))
    page.evaluate("""() => {
        window.centerX = node => {
            const rect = node.getBoundingClientRect()
            return rect.left + rect.width / 2
        }
        window.aligned = () => {
            const button = $('.da-multi-btn,.library-top [data-action=multi],.chips [data-action=multi]')
            return Math.abs(centerX(button) - centerX($('[data-menu]'))) < 0.5
        }
    }""")


def check_lists(page: Page) -> None:
    details = ("favorites", "artist-detail", "album-detail", "playlist-detail")
    for screen in (*details, "recent", "search", "library"):
        show(page, screen)
        assert page.evaluate("aligned()"), screen
        if screen not in details:
            continue
        assert page.evaluate("pinned && !phone.classList.contains('docked')"), screen
        page.evaluate("setScrollInstant(900)")
        page.wait_for_function("phone.classList.contains('docked')")
        assert page.evaluate("""
            Math.abs(centerX($('.pin-title')) - centerX(phone)) < 0.5 &&
            Math.abs(pinned.head.getBoundingClientRect().bottom - pinned.bar.getBoundingClientRect().top) < 1 &&
            $('.pin-title').textContent === $('.dh-name,.pl-hero b').textContent && aligned()
        """), screen
        page.locator(".da-multi-btn").click()
        page.wait_for_function("!!pick('selectionBar') && (detailMulti || multi)")
        page.locator(".da-confirm").click()
        page.wait_for_function("!multi && !detailMulti && pinned !== null")
        page.evaluate("setScrollInstant(0)")
        page.wait_for_function("!phone.classList.contains('docked')")
    print("7 aligned lists and 4 sticky headers passed")


def check_song_picker(page: Page) -> None:
    show(page, "全库搜索初始")
    page.locator(".chips [data-action=multi]").click()
    assert page.evaluate("Math.abs(centerX($('.search-all .check')) - centerX($('.song .check'))) < 1")
    show(page, "playlist-detail")
    page.locator('[data-action="playlist-more"]').first.click()
    page.locator('[data-action="add-songs-to-playlist"]').first.click()
    page.locator(".add-tabs").wait_for()
    assert page.locator("[data-add-tab]").all_inner_texts() == ["所有音乐", "收藏", "最近播放"]
    assert page.evaluate("""() => {
        const tabs = $('.add-tabs'), search = $('.add-search'), list = $('.add-song-results')
        const y = el => el.getBoundingClientRect().y
        const top = y(search), bar = y(tabs)
        list.scrollTop = 150
        return list.scrollTop > 0 && y(search) === top && y(tabs) === bar &&
            getComputedStyle($('.add-tabs .active'), '::after').width === '26px' &&
            getComputedStyle(search).borderRadius === '24px'
    }""")
    page.locator("[data-add-id]").first.click()
    page.locator("[data-add-tab=recent]").click()
    assert page.locator("[data-add-confirm]").inner_text() == "添加 (1)"
    page.locator("[data-add-tab=all]").click()
    assert page.locator("[data-add-id]").first.get_attribute("aria-pressed") == "true"
    page.locator("[data-add-confirm]").click()
    page.wait_for_function("current === 'playlist-detail'")
    print("Pinned song picker, retained selection and checkbox alignment passed")


def check_controls(page: Page) -> None:
    show(page, "library")
    page.evaluate("setScrollInstant(170)")
    page.wait_for_function("page.scrollTop === 170")
    assert page.evaluate("""
        $('.song').getBoundingClientRect().top < $('.statusbar',phone).getBoundingClientRect().bottom &&
        getComputedStyle($('.search-wrap')).backgroundColor === 'rgba(0, 0, 0, 0)'
    """)
    # Locator.click scrolls the sticky element into view, changing the position under test.
    box = page.locator(".search-entry").bounding_box()
    assert box
    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
    page.locator("[data-action=exit-search]").click()
    page.wait_for_function("current === 'library' && page.scrollTop === 170")

    show(page, "recent")
    page.locator(".da-multi-btn").click()
    page.locator("[data-select]").first.click()
    assert page.evaluate("""
        selected.size === 1 && $('.recent-tools .da-playall').offsetWidth === 132 && !!pick('selectionBar')
    """)
    page.locator(".da-multi-btn").click()
    assert page.evaluate("!multi")

    show(page, "自定义配色")
    assert page.evaluate("""
        getComputedStyle($('.wall-row')).borderTopWidth === '0px' &&
        $$('[data-motion-level]').map(b => b.innerText).join('') === '减弱标准灵动' &&
        $$('.seg-cell').length === 36 &&
        $$('.seg-cell').every(e => parseFloat(getComputedStyle(e).borderRadius) >= e.offsetWidth / 2)
    """)
    print("Search restoration, recent selection and appearance controls passed")


if __name__ == "__main__":
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=os.environ.get("CHROMIUM_PATH"))
        page = browser.new_page(viewport={"width": 1400, "height": 960}, reduced_motion="reduce")
        page.set_default_timeout(5000)
        page.context.set_offline(True)
        errors = []
        page.on("pageerror", lambda error: errors.append(str(error)))
        check_lists(page)
        check_song_picker(page)
        check_controls(page)
        check_gallery(page)
        assert not errors, errors
        browser.close()
