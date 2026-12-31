const article = document.querySelector('article')
const md = markdownit({
  html: true,
  linkify: true,
  highlight(code, lang) {
    if (!hljs.getLanguage(lang)) return ''
    return '<pre><code class="hljs">' + hljs.highlight(code, { language: lang }).value + '</code></pre>'
  }
})

md.core.ruler.after('inline', 'tasks', state => {
  const tokens = state.tokens
  tokens.forEach((token, i) => {
    if (token.type !== 'inline' || tokens[i - 2]?.type !== 'list_item_open') return
    const first = token.children[0]
    if (first?.type !== 'text' || !/^\[[ xX]\]\s/.test(first.content)) return
    const box = new state.Token('html_inline', '', 0)
    box.content = '<input type="checkbox" disabled ' + (first.content[1] === ' ' ? '' : 'checked') + '> '
    first.content = first.content.slice(4)
    token.children.unshift(box)
  })
})

const ALLOWED_TAGS = new Set([
  'div', 'p', 'span', 'br', 'hr',
  'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
  'strong', 'b', 'em', 'i', 'u', 's', 'del', 'ins', 'mark', 'small', 'sub', 'sup', 'kbd',
  'code', 'pre', 'blockquote', 'q', 'cite', 'abbr',
  'ul', 'ol', 'li', 'dl', 'dt', 'dd',
  'table', 'thead', 'tbody', 'tfoot', 'tr', 'th', 'td', 'caption',
  'a', 'img', 'details', 'summary', 'figure', 'figcaption', 'input'
])
const DROP_TAGS = new Set([
  'script', 'style', 'iframe', 'frame', 'frameset', 'object', 'embed', 'applet',
  'form', 'textarea', 'select', 'button', 'meta', 'link', 'base', 'title',
  'noscript', 'template', 'svg', 'math', 'source'
])
const SHIELD_COLORS = {
  brightgreen: '#34a853', green: '#2e9e5b', yellowgreen: '#8fb339', yellow: '#d4a72c',
  orange: '#e07a24', red: '#d94848', blue: '#2563eb', lightgrey: '#8c959f',
  lightgray: '#8c959f', gray: '#6e7781', grey: '#6e7781', blueviolet: '#7c3aed',
  purple: '#7c3aed', pink: '#db2777', informational: '#2563eb', success: '#2e9e5b',
  important: '#e07a24', critical: '#d94848', inactive: '#8c959f'
}
const ALERTS = {
  note: { label: 'Note', icon: 'ℹ' },
  tip: { label: 'Tip', icon: '✦' },
  important: { label: 'Important', icon: '⚑' },
  warning: { label: 'Warning', icon: '▲' },
  caution: { label: 'Caution', icon: '⊘' }
}

function safeColor(raw) {
  if (!raw) return '#2563eb'
  const v = raw.trim().toLowerCase()
  if (SHIELD_COLORS[v]) return SHIELD_COLORS[v]
  const hex = v.startsWith('#') ? v : '#' + v
  return /^#[0-9a-f]{3}([0-9a-f]{3})?$/i.test(hex) ? hex : '#2563eb'
}

function decodeShieldText(part) {
  let text = part
  try { text = decodeURIComponent(part) } catch {}
  return text.replace(/--/g, '\u0001').replace(/__/g, '\u0002').replace(/_/g, ' ').replace(/\u0001/g, '-').replace(/\u0002/g, '_')
}

function buildOfflineBadge(src, alt) {
  let url
  try { url = new URL(src) } catch { return null }
  if (!/(?:^|\.)shields\.io$/i.test(url.hostname)) return null
  const m = url.pathname.match(/^\/badge\/(.+?)(?:\.svg)?$/i)
  if (!m) return null
  const body = m[1].replace(/--/g, '\u0000')
  const parts = body.split('-').map(p => p.replace(/\u0000/g, '--'))
  let label = '', message = '', color = ''
  if (parts.length >= 3) {
    color = parts.pop()
    label = decodeShieldText(parts.shift())
    message = decodeShieldText(parts.join('-'))
  } else if (parts.length === 2) {
    message = decodeShieldText(parts[0])
    color = parts[1]
  } else {
    message = decodeShieldText(parts[0])
  }
  if (url.searchParams.get('label')) label = url.searchParams.get('label')
  if (url.searchParams.get('color')) color = url.searchParams.get('color')
  if (!label && !message) return null
  const badge = document.createElement('span')
  badge.className = 'mt-badge'
  if (alt) badge.title = alt
  if (label) {
    const k = document.createElement('span')
    k.className = 'mt-badge-k'
    k.textContent = label
    badge.append(k)
  }
  const v = document.createElement('span')
  v.className = 'mt-badge-v'
  v.style.background = safeColor(color)
  v.textContent = message || label
  badge.append(v)
  return badge
}

function isSafeHref(href) {
  const v = href.trim()
  if (!v) return false
  if (v.startsWith('#')) return true
  if (/^(?:https?|mailto):/i.test(v)) return true
  return !/^[a-z][a-z0-9+.-]*:/i.test(v) && !v.startsWith('//')
}

function sanitizeClasses(raw) {
  if (!raw) return ''
  return raw.split(/\s+/).filter(c => /^(?:hljs(?:-[a-z0-9_-]+)?|language-[a-z0-9_+-]+|mt-[a-z0-9_-]+)$/i.test(c)).join(' ')
}

function sanitizeNode(node, base) {
  if (node.nodeType === Node.TEXT_NODE) return document.createTextNode(node.textContent)
  if (node.nodeType !== Node.ELEMENT_NODE) return null
  const tag = node.tagName.toLowerCase()
  if (DROP_TAGS.has(tag)) return null

  if (!ALLOWED_TAGS.has(tag)) {
    const frag = document.createDocumentFragment()
    for (const child of node.childNodes) {
      const clean = sanitizeNode(child, base)
      if (clean) frag.append(clean)
    }
    return frag
  }

  if (tag === 'input') {
    if ((node.getAttribute('type') || '').toLowerCase() !== 'checkbox') return null
    const box = document.createElement('input')
    box.type = 'checkbox'
    box.disabled = true
    if (node.hasAttribute('checked')) box.checked = true
    return box
  }

  if (tag === 'img') {
    const src = (node.getAttribute('src') || '').trim()
    const alt = node.getAttribute('alt') || ''
    if (!src) return alt ? document.createTextNode(alt) : null
    if (/^(?:[a-z][a-z0-9+.-]*:|\/\/)/i.test(src)) {
      const badge = buildOfflineBadge(src, alt)
      if (badge) return badge
      if (!alt) return null
      const pill = document.createElement('span')
      pill.className = 'mt-remote-img'
      pill.textContent = alt
      pill.title = src
      return pill
    }
    const img = document.createElement('img')
    try { img.src = new URL(src, base).href } catch { return alt ? document.createTextNode(alt) : null }
    if (alt) img.alt = alt
    const title = node.getAttribute('title')
    if (title) img.title = title
    for (const dim of ['width', 'height']) {
      const val = (node.getAttribute(dim) || '').trim()
      if (/^\d{1,4}$/.test(val)) img.setAttribute(dim, val)
    }
    return img
  }

  const el = document.createElement(tag)
  const title = node.getAttribute('title')
  if (title) el.title = title
  const dir = (node.getAttribute('dir') || '').toLowerCase()
  if (dir === 'ltr' || dir === 'rtl' || dir === 'auto') el.dir = dir

  const rawAlign = (node.getAttribute('align') || node.style?.textAlign || '').trim().toLowerCase()
  if (['left', 'center', 'right', 'justify'].includes(rawAlign)) el.dataset.align = rawAlign

  if (tag === 'code' || tag === 'pre' || tag === 'span') {
    const cls = sanitizeClasses(node.getAttribute('class'))
    if (cls) el.className = cls
  }
  if (tag === 'a') {
    const href = node.getAttribute('href') || ''
    if (isSafeHref(href)) el.setAttribute('href', href.trim())
  }
  if (tag === 'details' && node.hasAttribute('open')) el.open = true
  if (tag === 'ol') {
    const start = (node.getAttribute('start') || '').trim()
    if (/^\d{1,6}$/.test(start)) el.setAttribute('start', start)
  }
  if (tag === 'td' || tag === 'th') {
    for (const spanAttr of ['colspan', 'rowspan']) {
      const val = (node.getAttribute(spanAttr) || '').trim()
      if (/^\d{1,3}$/.test(val)) el.setAttribute(spanAttr, val)
    }
  }

  for (const child of node.childNodes) {
    const clean = sanitizeNode(child, base)
    if (clean) el.append(clean)
  }
  return el
}

function enhanceAlerts() {
  for (const bq of article.querySelectorAll('blockquote')) {
    const p = bq.firstElementChild
    if (!p || p.tagName !== 'P' || !p.firstChild || p.firstChild.nodeType !== Node.TEXT_NODE) continue
    const match = p.firstChild.textContent.match(/^\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\](?:\r?\n|\s*$)/i)
    if (!match) continue
    const kind = match[1].toLowerCase()
    const info = ALERTS[kind]
    p.firstChild.textContent = p.firstChild.textContent.slice(match[0].length)
    if (!p.textContent.trim() && p.children.length === 0) p.remove()
    bq.classList.add('mt-alert', 'mt-alert-' + kind)
    const header = document.createElement('p')
    header.className = 'mt-alert-title'
    header.textContent = info.icon + ' ' + info.label
    bq.prepend(header)
  }
}

function wrapTables() {
  for (const table of article.querySelectorAll('table')) {
    if (table.parentElement?.classList.contains('mt-table-wrap')) continue
    const wrap = document.createElement('div')
    wrap.className = 'mt-table-wrap'
    table.replaceWith(wrap)
    wrap.append(table)
  }
}

function enhanceCodeBlocks() {
  for (const pre of article.querySelectorAll('pre')) {
    const code = pre.querySelector('code')
    if (!code || code.classList.contains('language-mermaid')) continue
    if (pre.parentElement?.classList.contains('mt-pre-wrap')) continue
    const wrap = document.createElement('div')
    wrap.className = 'mt-pre-wrap'
    pre.replaceWith(wrap)
    wrap.append(pre)
    const btn = document.createElement('button')
    btn.type = 'button'
    btn.className = 'mt-copy-btn'
    btn.textContent = '复制'
    let resetTimer
    btn.onclick = e => {
      e.stopPropagation()
      window.webkit?.messageHandlers?.copy?.postMessage(code.textContent || '')
      btn.textContent = '已复制 ✓'
      btn.classList.add('copied')
      clearTimeout(resetTimer)
      resetTimer = setTimeout(() => {
        btn.textContent = '复制'
        btn.classList.remove('copied')
      }, 1500)
    }
    wrap.append(btn)
  }
}

// In-page find (⌘F / ⌘G / ⇧⌘G)
let findMarks = [], findIndex = -1, findQuery = ''

function mtClearFind() {
  for (const mark of findMarks) {
    const parent = mark.parentNode
    if (!parent) continue
    parent.replaceChild(document.createTextNode(mark.textContent), mark)
    parent.normalize()
  }
  findMarks = []
  findIndex = -1
  findQuery = ''
}

function mtFind(query, step = 0) {
  const q = (query || '').trim()
  if (!q) {
    mtClearFind()
    return { total: 0, current: 0 }
  }
  if (q.toLowerCase() !== findQuery.toLowerCase() || findMarks.length === 0) {
    mtClearFind()
    findQuery = q
    const needle = q.toLowerCase()
    const nodes = []
    const walker = document.createTreeWalker(article, NodeFilter.SHOW_TEXT, {
      acceptNode(n) {
        if (!n.nodeValue || !n.nodeValue.trim()) return NodeFilter.FILTER_REJECT
        if (n.parentElement?.closest('button, .mt-copy-btn, .diagram, script, style')) return NodeFilter.FILTER_REJECT
        return NodeFilter.FILTER_ACCEPT
      }
    })
    let cur
    while ((cur = walker.nextNode())) nodes.push(cur)
    for (const node of nodes) {
      const text = node.nodeValue
      const lower = text.toLowerCase()
      let pos = 0, idx = lower.indexOf(needle, pos)
      if (idx < 0) continue
      const frag = document.createDocumentFragment()
      while (idx >= 0) {
        if (idx > pos) frag.append(document.createTextNode(text.slice(pos, idx)))
        const mark = document.createElement('mark')
        mark.className = 'mt-find'
        mark.textContent = text.slice(idx, idx + q.length)
        frag.append(mark)
        findMarks.push(mark)
        pos = idx + q.length
        idx = lower.indexOf(needle, pos)
      }
      if (pos < text.length) frag.append(document.createTextNode(text.slice(pos)))
      node.parentNode.replaceChild(frag, node)
    }
    findIndex = findMarks.length ? 0 : -1
  } else if (step !== 0 && findMarks.length) {
    findIndex = (findIndex + step + findMarks.length) % findMarks.length
  }
  for (const m of findMarks) m.classList.remove('mt-find-current')
  if (findIndex >= 0 && findMarks[findIndex]) {
    const active = findMarks[findIndex]
    active.classList.add('mt-find-current')
    active.scrollIntoView({ behavior: 'smooth', block: 'center' })
  }
  return { total: findMarks.length, current: findMarks.length ? findIndex + 1 : 0 }
}

// Image & diagram Lightbox
let lightbox = null
function closeLightbox() {
  if (lightbox) { lightbox.remove(); lightbox = null }
}
function openLightbox(content) {
  closeLightbox()
  const overlay = document.createElement('div')
  overlay.className = 'mt-lightbox'
  overlay.onclick = closeLightbox
  overlay.append(content)
  document.body.append(overlay)
  lightbox = overlay
}
document.addEventListener('keydown', e => {
  if (e.key === 'Escape' && lightbox) {
    e.preventDefault()
    closeLightbox()
  }
})

function collectOutline() {
  return [...article.querySelectorAll('h1,h2,h3,h4,h5,h6')]
    .map(el => ({ id: el.id, level: Number(el.tagName[1]), text: el.textContent.trim() }))
    .filter(item => item.id && item.text)
}

window.mtFind = mtFind
window.mtClearFind = mtClearFind
window.mtOutline = collectOutline
window.mtScrollTo = id => document.getElementById(id)?.scrollIntoView({ behavior: 'smooth', block: 'start' })
window.mtScrollY = () => window.scrollY

let version = 0, library, queue = Promise.resolve(), current
const dark = matchMedia('(prefers-color-scheme: dark)')

function diagrams(id, top) {
  const blocks = [...article.querySelectorAll('code.language-mermaid')]
  if (!blocks.length) return
  library ??= new Promise((resolve, reject) => {
    const script = document.createElement('script')
    script.src = 'mermaid.min.js'
    script.onload = resolve
    script.onerror = reject
    document.head.append(script)
  })
  queue = queue.then(async () => {
    await library
    if (version !== id) return
    mermaid.initialize({ startOnLoad: false, securityLevel: 'strict', theme: dark.matches ? 'dark' : 'default', suppressErrorRendering: true })
    for (const [i, block] of blocks.entries()) {
      if (version !== id) return
      try {
        const { svg } = await mermaid.render('graph' + id + 'x' + i, block.textContent)
        const div = document.createElement('div')
        div.className = 'diagram'
        div.innerHTML = svg
        block.parentNode.replaceWith(div)
      } catch (e) { block.title = String(e) }
    }
    if (version === id && top > 0 && Math.abs(scrollY - top) > 4) scrollTo(0, top)
  }).catch(console.error)
}

function heading(tokens) {
  const h = tokens.findIndex(t => t.type === 'heading_open' && t.tag === 'h1')
  if (h >= 0) return tokens[h + 1].children.map(t => t.content).join('').trim()
  for (const t of tokens) {
    if (t.type === 'html_block' || t.type === 'html_inline') {
      const m = t.content.match(/<h1\b[^>]*>([\s\S]*?)<\/h1>/i)
      if (m) return m[1].replace(/<[^>]+>/g, '').trim()
    }
  }
  return ''
}

function render(source, base, keep, restoreY = 0) {
  closeLightbox()
  const activeQuery = keep ? findQuery : ''
  mtClearFind()
  const top = keep ? scrollY : (typeof restoreY === 'number' && restoreY > 0 ? restoreY : 0)
  current = { source, base }
  const tokens = md.parse(source, { base })
  const rawHtml = md.renderer.render(tokens, md.options, { base })
  const parsed = new DOMParser().parseFromString(rawHtml, 'text/html')
  article.replaceChildren()
  for (const child of parsed.body.childNodes) {
    const clean = sanitizeNode(child, base)
    if (clean) article.append(clean)
  }
  enhanceAlerts()
  wrapTables()
  enhanceCodeBlocks()
  const used = new Set()
  for (const el of article.querySelectorAll('h1,h2,h3,h4,h5,h6')) {
    const slug = el.textContent.toLowerCase().trim().replace(/[^\p{L}\p{N}\s_-]/gu, '').replace(/\s/g, '-')
    let name = slug, n = 0
    while (used.has(name)) name = slug + '-' + (++n)
    el.id = name
    used.add(name)
  }
  window.webkit?.messageHandlers?.outline?.postMessage(collectOutline())
  scrollTo(0, top)
  diagrams(++version, top)
  if (activeQuery) mtFind(activeQuery, 0)
  return article.querySelector('h1')?.textContent?.trim() || heading(tokens)
}

dark.onchange = () => { if (current) render(current.source, current.base, true) }
article.onclick = e => {
  if (e.target.closest('.mt-copy-btn')) return
  const link = e.target.closest('a')
  if (link) {
    e.preventDefault()
    const href = link.getAttribute('href')
    if (!href) return
    if (href.startsWith('#')) document.getElementById(decodeURIComponent(href.slice(1)))?.scrollIntoView({ behavior: 'smooth', block: 'start' })
    else window.webkit.messageHandlers.link.postMessage(href)
    return
  }
  const img = e.target.closest('img')
  if (img && img.src) {
    const big = document.createElement('img')
    big.src = img.src
    if (img.alt) big.alt = img.alt
    openLightbox(big)
    return
  }
  const diagram = e.target.closest('.diagram')
  const svg = diagram?.querySelector('svg')
  if (svg) {
    const box = document.createElement('div')
    box.className = 'mt-lightbox-svg'
    box.append(svg.cloneNode(true))
    openLightbox(box)
  }
}
