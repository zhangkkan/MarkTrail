import {Grid} from './table.js'
import {fenced} from './blocks.js'
import {EditorSelection, StateField} from '@codemirror/state'
import {Decoration, EditorView, WidgetType, keymap} from '@codemirror/view'
import {syntaxTree} from '@codemirror/language'

// Widgets only write through CodeMirror transactions, so toggles participate in undo.
class Bullet extends WidgetType {
  toDOM() {
    const el=document.createElement('span')
    el.textContent='•'
    return el
  }
}

class TaskBox extends WidgetType {
  constructor(checked) { super(); this.checked=checked }
  eq(other) { return this.checked===other.checked }
  toDOM(view) {
    const box=document.createElement('input')
    box.type='checkbox'
    box.checked=this.checked
    box.setAttribute('aria-label','切换任务状态')
    box.onmousedown=e=>e.preventDefault()
    box.onchange=()=>{
      const from=view.posAtDOM(box)+1
      view.dispatch({changes:{from,to:from+1,insert:box.checked?'x':' '},userEvent:'input.task'})
      view.focus()
    }
    return box
  }
}

class ImagePreview extends WidgetType {
  constructor(source,content) { super(); Object.assign(this,{source,content}) }
  eq(other) { return this.source===other.source && this.content===other.content }
  toDOM(view) {
    const box=document.createElement('span')
    box.className='mt-preview'
    box.title='点击编辑 Markdown'
    const edit=offset=>{
      const anchor=view.posAtDOM(box)+offset
      view.dispatch({selection:{anchor},scrollIntoView:true})
      view.focus()
    }
    const img=document.createElement('img')
    img.alt=this.source.slice(2,this.source.indexOf(']')) || '图片'
    img.onload=()=>view.requestMeasure()
    img.src=this.content
    box.append(img)
    box.onclick=()=>edit(2)
    return box
  }
}

function decorations(state,base) {
  const {doc,selection}=state
  const ranges=[]
  const active=(from,to)=>selection.ranges.some(r=>r.from<=to && r.to>=from)
  const mark=(from,to,cls)=>{
    if(to>from) ranges.push(Decoration.mark({class:'mt-'+cls}).range(from,to))
  }
  const replace=(from,to,widget,block=false)=>{
    if(to>from) ranges.push(Decoration.replace({widget,block}).range(from,to))
  }
  const line=(pos,cls)=>ranges.push(Decoration.line({class:'mt-'+cls}).range(doc.lineAt(pos).from))
  const space=pos=>pos+Number(/[ \t]/.test(doc.sliceString(pos,pos+1)))
  syntaxTree(state).iterate({enter(ref){
    const {name,from,to}=ref
    const node=ref.node
    const heading=/^(?:ATX|Setext)Heading([1-6])$/.exec(name)
    if(heading) line(from,'h'+heading[1])
    switch(name) {
      case 'HeaderMark':
      case 'QuoteMark': {
        const end=space(to)
        if(!active(from,end)) replace(from,end)
        else mark(from,to,'syntax')
        break
      }
      case 'Blockquote':
      case 'FencedCode':
      case 'CodeBlock': {
        const quote=name==='Blockquote'
        for(let i=doc.lineAt(from).number;i<=doc.lineAt(to).number;i++)
          line(doc.line(i).from,quote?'quote':'block')
        if(!quote) {
          if(name==='FencedCode') fenced(node,doc,active,ranges)
          return false
        }
        break
      }
      case 'StrongEmphasis': mark(from,to,'strong'); break
      case 'Emphasis': mark(from,to,'em'); break
      case 'Strikethrough': mark(from,to,'strike'); break
      case 'InlineCode': mark(from,to,'code'); break
      case 'EmphasisMark':
      case 'StrikethroughMark':
      case 'CodeMark':
        if(!active(node.parent.from,node.parent.to)) replace(from,to)
        else mark(from,to,'syntax')
        break
      case 'Link': {
        const end=node.getChildren('LinkMark')[1]?.from
        if(end && end>from+1) {
          mark(from+1,end,'link')
          if(!active(from,to) && doc.lineAt(end).number===doc.lineAt(to).number) {
            replace(from,from+1)
            replace(end,to)
          } else mark(end,to,'syntax')
        }
        break
      }
      case 'Image': {
        const url=node.getChild('URL')
        if(!url || active(from+1,to-1) || doc.lineAt(from).number!==doc.lineAt(to).number) break
        const path=doc.sliceString(url.from,url.to).replace(/^<|>$/g,'')
        if(!path || /^(?:[a-z][\w+.-]*:|\/\/)/i.test(path)) break
        try {
          const src=new URL(path,base)
          if(src.protocol==='mtimage:' && src.host==='local')
            replace(from,to,new ImagePreview(doc.sliceString(from,to),src.href))
        } catch { /* Leave malformed paths editable. */ }
        return false
      }
      case 'ListMark': {
        const item=node.parent
        const task=item.getChild('Task')?.getChild('TaskMarker')
        if(task && !active(from,task.to)) replace(from,task.from)
        else if(!task && item.parent.name==='BulletList' && !active(from,to)) replace(from,to,new Bullet())
        break
      }
      case 'TaskMarker':
        if(!active(node.parent.parent.from,to))
          replace(from,to,new TaskBox(doc.sliceString(from+1,to-1)!==' '))
        break
      case 'HorizontalRule':
        if(!active(from,to)) { line(from,'rule'); replace(from,to) }
        break
      case 'Table': {
        if(doc.lineAt(from).from===from && doc.lineAt(to).to===to &&
           !selection.ranges.some(r=>r.from<to && r.to>from)) {
          replace(from,to,new Grid(doc.sliceString(from,to)),true)
        } else {
          for(let i=doc.lineAt(from).number;i<=doc.lineAt(to).number;i++) line(doc.line(i).from,'block')
        }
        return false
      }
    }
  }})
  return Decoration.set(ranges,true)
}

function wrap(marker,tail=marker) {
  return view=>{
    const {state}=view
    const spec=state.changeByRange(({from,to})=>{
      const left=from-marker.length,right=to+tail.length
      if(left>=0 && state.sliceDoc(left,from)===marker && state.sliceDoc(to,right)===tail) {
        return {changes:[{from:left,to:from},{from:to,to:right}],range:EditorSelection.range(left,to-marker.length)}
      }
      const start=from+marker.length
      return {changes:{from,to,insert:marker+state.sliceDoc(from,to)+tail},range:EditorSelection.range(start,to+marker.length)}
    })
    view.dispatch(spec,{scrollIntoView:true,userEvent:'input.format'})
    return true
  }
}

export function liveMode(base) {
  const build=state=>decorations(state,base)
  return [
    EditorView.editorAttributes.of({class:'mt-live'}),
    StateField.define({
      create:build,
      update(value,tr) {
        return tr.docChanged || tr.selection || syntaxTree(tr.startState)!==syntaxTree(tr.state)
          ? build(tr.state) : value
      },
      provide:field=>EditorView.decorations.from(field)
    }),
    keymap.of([
      {key:'Mod-b',run:wrap('**')},
      {key:'Mod-i',run:wrap('*')},
      {key:'Mod-k',run:wrap('[','](https://)')}
    ])
  ]
}
