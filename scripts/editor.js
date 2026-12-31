import {liveMode} from './live.js'
import {Compartment, EditorState} from '@codemirror/state'
import {EditorView, keymap, lineNumbers} from '@codemirror/view'
import {history, historyKeymap, defaultKeymap, undo, redo} from '@codemirror/commands'
import {syntaxHighlighting} from '@codemirror/language'
import {markdown, markdownLanguage} from '@codemirror/lang-markdown'
import {classHighlighter} from '@lezer/highlight'

let view, bom, eol, separators, live=false, base
const display=new Compartment()
const presentation=()=>live ? liveMode(base) : [lineNumbers(), syntaxHighlighting(classHighlighter)]
function switchMode(enabled) {
  if(live!==enabled) {
    live=enabled
    view.dispatch({effects:display.reconfigure(presentation()),scrollIntoView:true})
  }
  view.focus()
}
const notify = value => window.webkit.messageHandlers.draft.postMessage(value)
function text(doc) {
  // Retain the original line separators for unchanged lines, including mixed files.
  return bom + doc.toJSON().map((line,i) => line + (separators[i] ?? '')).join('')
}
function changed(update) {
  if (!update.docChanged) return
  const next = []
  let cursor = 0
  update.changes.iterChanges((from,to,_,__,insert) => {
    const start = update.startState.doc.lineAt(from).number - 1
    const end = update.startState.doc.lineAt(to).number - 1
    for (;cursor<start;cursor++) next.push(separators[cursor])
    for (let i=0;i<insert.lines-1;i++) next.push(i+start<end ? separators[i+start] : eol)
    cursor=end
  })
  separators = next.concat(separators.slice(cursor))
  notify(text(update.state.doc))
}
function start(source) {
  bom=source.startsWith('\uFEFF')?'\uFEFF':''
  separators=source.match(/\r\n|\r|\n/g) ?? []
  eol=separators[0] ?? '\n'
  const state=EditorState.create({
    doc:source.slice(bom.length),
    extensions:[history(), display.of(presentation()), EditorView.lineWrapping,
      markdown({base:markdownLanguage}),
      keymap.of([...historyKeymap,...defaultKeymap]),
      EditorView.updateListener.of(changed)]
  })
  if(view) view.setState(state)
  else {
    view=new EditorView({state,parent:document.body})
    view.focus()
  }
}
window.editor={
  start(source,enabled,url) {
    live=enabled
    base=url
    start(source)
  },
  switchMode,
  addBlock(type) {
    if(!live) return
    const {from,to}=view.state.selection.main
    const selected=view.state.sliceDoc(from,to)
    const templates={
      table:'| 标题 | 说明 |\n| --- | --- |\n|  |  |',
      code:'```javascript\n'+selected+'\n```',
      mermaid:'```mermaid\n'+(selected || 'graph LR\n  A[开始] --> B[完成]')+'\n```'
    }
    const start=type==='table'?to:from
    const insert=(start?'\n\n':'')+templates[type]+'\n\n'
    view.dispatch({changes:{from:start,to,insert},selection:{anchor:start+insert.length},
      userEvent:'input.block',scrollIntoView:true})
    view.focus()
  },
  addImage(path) {
    const link='![图片]('+path+')'
    const field=document.activeElement
    if(field.matches('.mt-grid input')) {
      field.setRangeText(link,field.selectionStart,field.selectionEnd,'end')
      field.dispatchEvent(new Event('input'))
      return
    }
    view.dispatch(view.state.replaceSelection(link),{userEvent:'input.paste',scrollIntoView:true})
    view.focus()
  },
  undo:()=>undo(view),
  redo:()=>redo(view),
  insert:value=>view.dispatch(view.state.replaceSelection(value)),
  find(query,step=0) {
    const q=(query||'').trim()
    if(!q) { editor._find={q:'',idx:-1}; return {total:0,current:0} }
    const content=view.state.doc.toString().toLowerCase()
    const needle=q.toLowerCase()
    const hits=[]
    let pos=0, idx=content.indexOf(needle,pos)
    while(idx>=0) { hits.push([idx,idx+q.length]); pos=idx+q.length; idx=content.indexOf(needle,pos) }
    if(!hits.length) { editor._find={q,idx:-1}; return {total:0,current:0} }
    const prev=editor._find ?? {q:'',idx:-1}
    let next=prev.q.toLowerCase()===needle && prev.idx>=0 ? (prev.idx+step+hits.length)%hits.length : 0
    if(next>=hits.length) next=0
    editor._find={q,idx:next}
    const [anchor,head]=hits[next]
    view.dispatch({selection:{anchor,head},scrollIntoView:true})
    return {total:hits.length,current:next+1}
  },
  clearFind() { editor._find={q:'',idx:-1} },
  jumpToHeading(text) {
    if(!text) return
    const target=text.trim().toLowerCase()
    const lines=view.state.doc.lines
    for(let i=1;i<=lines;i++) {
      const line=view.state.doc.line(i)
      const cleaned=line.text.replace(/^\s*#{1,6}\s+/,'').replace(/<[^>]+>/g,'').trim().toLowerCase()
      if(cleaned===target && (/^\s*#{1,6}\s+/.test(line.text) || /<h[1-6]\b/i.test(line.text))) {
        view.dispatch({selection:{anchor:line.from},scrollIntoView:true})
        view.focus()
        return
      }
    }
  },
  reload(source,original) {
    if(view.composing || text(view.state.doc)!==original) return false
    const pos=Math.min(view.state.selection.main.head,source.length)
    const scroll=view.scrollDOM.scrollTop
    start(source)
    view.dispatch({selection:{anchor:Math.min(pos,view.state.doc.length)}})
    view.scrollDOM.scrollTop=scroll
    return true
  }
}
