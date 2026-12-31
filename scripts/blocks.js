import {Decoration,WidgetType} from '@codemirror/view'

const languages=['text','javascript','typescript','python','swift','java','go','rust','bash','sql','json','yaml','html','css','cpp','c','ruby','php','markdown','mermaid']
const cache=new Map()
function tokens(source,lang) {
  if(!hljs.getLanguage(lang) || source.length>80000) return []
  const key=lang+'\n'+source
  if(cache.has(key)) return cache.get(key)
  const spans=[]
  const template=document.createElement('template')
  template.innerHTML=hljs.highlight(source,{language:lang,ignoreIllegals:true}).value
  let offset=0
  function visit(node) {
    const start=offset
    if(node.nodeType===Node.TEXT_NODE) offset+=node.length
    else {
      for(const child of node.childNodes) visit(child)
      if(node.className && offset>start) spans.push([start,offset,node.className])
    }
  }
  visit(template.content)
  if(cache.size>=24) cache.delete(cache.keys().next().value)
  cache.set(key,spans)
  return spans
}

class CodeHeader extends WidgetType {
  constructor(lang,prefix) { super(); this.lang=lang; this.prefix=prefix }
  eq(other) { return this.lang===other.lang && this.prefix===other.prefix }
  toDOM(view) {
    const bar=document.createElement('span')
    bar.className='mt-tools mt-codebar'
    const select=bar.appendChild(document.createElement('select'))
    select.setAttribute('aria-label','代码语言')
    for(const value of new Set([this.lang,...languages])) {
      select.add(new Option(value || '纯文本',value))
    }
    select.onchange=()=>{
      const from=view.posAtDOM(bar)+this.prefix
      view.dispatch({changes:{from,to:from+this.lang.length,insert:select.value},userEvent:'input.language'})
      view.focus()
    }
    const copy=bar.appendChild(document.createElement('button'))
    copy.textContent='复制代码'
    copy.onclick=()=>{
      const doc=view.state.doc
      const first=doc.lineAt(view.posAtDOM(bar))
      const fence=first.text.trimStart().match(/^`{3,}|^~{3,}/)?.[0]
      if(!fence) return
      let end=doc.length
      for(let i=first.number+1;i<=doc.lines;i++) {
        const row=doc.line(i)
        if(row.text.trim().startsWith(fence) && [...row.text.trim()].every(c=>c===fence[0])) {
          end=row.from-1
          break
        }
      }
      window.webkit.messageHandlers.codeCopy.postMessage(doc.sliceString(first.to+1,Math.max(first.to+1,end)))
      copy.textContent='已复制'
      setTimeout(()=>copy.textContent='复制代码',1200)
    }
    return bar
  }
}

const dark=matchMedia('(prefers-color-scheme: dark)')
let library, serial=0, queue=Promise.resolve()
function loadMermaid() {
  return library ??= new Promise((resolve,reject)=>{
    const script=document.createElement('script')
    script.src='mermaid.min.js'
    script.onload=resolve
    script.onerror=reject
    document.head.append(script)
  })
}

class Diagram extends WidgetType {
  constructor(source) { super(); this.source=source }
  eq(other) { return this.source===other.source }
  toDOM(view) {
    const box=document.createElement('div')
    box.className='mt-diagram'
    box.textContent='正在绘制…'
    box.redraw=()=>{
      clearTimeout(box.timer)
      const id=box.ticket=++serial
      const current=()=>box.isConnected && id===box.ticket
      box.timer=setTimeout(()=>{
        queue=queue.then(async()=>{
          if(!current()) return
          await loadMermaid()
          if(!current()) return
          mermaid.initialize({startOnLoad:false,securityLevel:'strict',theme:dark.matches?'dark':'default',
            htmlLabels:false,flowchart:{htmlLabels:false},suppressErrorRendering:true})
          const {svg}=await mermaid.render('mtGraph'+id,box.source)
          if(!current()) return
          const img=new Image()
          img.alt='Mermaid 图表'
          img.onload=()=>view.requestMeasure()
          img.src='data:image/svg+xml;charset=utf-8,'+encodeURIComponent(svg)
          box.replaceChildren(img)
          box.classList.remove('mt-error')
          view.requestMeasure()
        }).catch(error=>{
          if(!current()) return
          box.classList.add('mt-error')
          box.textContent='Mermaid 暂时无法绘制 · '+String(error.message??error).slice(0,220)
          view.requestMeasure()
        })
      },300)
    }
    dark.addEventListener('change',box.redraw)
    this.updateDOM(box)
    return box
  }
  updateDOM(box) { box.source=this.source; box.redraw(); return true }
  destroy(box) {
    clearTimeout(box.timer)
    box.ticket=0
    dark.removeEventListener('change',box.redraw)
  }
}

export function fenced(node,doc,active,ranges) {
  const [open,close]=node.getChildren('CodeMark')
  if(!open) return
  const first=doc.lineAt(open.from)
  const info=node.getChild('CodeInfo')
  const lang=info ? doc.sliceString(info.from,info.to).split(/\s/)[0] : ''
  const end=close ? doc.lineAt(close.from).from-1 : node.to
  const source=doc.sliceString(first.to+1,Math.max(first.to+1,end))
  if(!active(first.from,first.to)) {
    const header=new CodeHeader(lang,(info?.from??open.to)-open.from)
    ranges.push(Decoration.replace({widget:header}).range(open.from,first.to))
  }
  if(close && !active(close.from,close.to)) ranges.push(Decoration.replace({}).range(close.from,close.to))
  if(lang.toLowerCase()==='mermaid') {
    if(source.trim()) ranges.push(Decoration.widget({widget:new Diagram(source),block:true,side:1}).range(node.to))
  } else if(lang && source) {
    for(const [a,b,cls] of tokens(source,lang))
      ranges.push(Decoration.mark({class:cls}).range(first.to+1+a,first.to+1+b))
  }
}
