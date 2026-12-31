import {WidgetType} from '@codemirror/view'
import {isolateHistory} from '@codemirror/commands'

// Keep cell padding and optional outer pipes intact when editing a single value.
function split(line) {
  const cells=[]
  let start=0, escaped=false
  for(let i=0;i<line.length;i++) {
    if(line[i]==='|' && !escaped) {
      cells.push(line.slice(start,i))
      start=i+1
    }
    escaped=line[i]==='\\' && !escaped
  }
  cells.push(line.slice(start))
  const left=cells.length>1 && !cells[0].trim() ? cells.shift()+'|' : ''
  const right=cells.length>1 && !cells.at(-1).trim() ? '|'+cells.pop() : ''
  return {left,right,cells}
}
const plain=value=>value.trim().replace(/\\\|/g,'|')
function setCell(row,x,value) {
  while(row.cells.length<=x) row.cells.push('  ')
  const old=row.cells[x]
  const escaped=value.replace(/\|/g,'\\|')
  row.cells[x]=old.trim() ? old.replace(/\S.*?(?=\s*$)/,()=>escaped) : ' '+escaped+' '
}
const alignment=s=>s?.trim().startsWith(':') && s.trim().endsWith(':') ? 'center'
  : s?.trim().endsWith(':') ? 'right' : 'left'

export class Grid extends WidgetType {
  constructor(source) { super(); this.source=source }
  eq(other) { return this.source===other.source }
  updateDOM(root) {
    return root.source===this.source
  }
  toDOM(view) {
    const root=document.createElement('div')
    root.className='mt-grid'
    root.source=this.source
    const rows=this.source.split('\n').map(split)
    const width=Math.max(...rows.map(r=>r.cells.length))
    const body=[rows[0],...rows.slice(2)]
    const bar=root.appendChild(document.createElement('div'))
    bar.className='mt-tools'
    const table=root.appendChild(document.createElement('table'))
    let x=width-1,y=body.length-1
    function commit(structure=false) {
      const from=view.posAtDOM(root)
      const to=from+root.source.length
      if(view.state.sliceDoc(from,to)!==root.source) return
      const insert=rows.map(r=>r.left+r.cells.join('|')+r.right).join('\n')
      if(root.source===insert) return
      if(!structure) root.source=insert
      view.dispatch({changes:{from,to,insert},annotations:isolateHistory.of('full'),userEvent:'input.table'})
      if(structure) view.requestMeasure()
    }
    function button(title,fn,disabled=false) {
      const b=bar.appendChild(document.createElement('button'))
      b.textContent=title
      b.disabled=disabled
      b.onmousedown=e=>e.preventDefault()
      b.onclick=()=>{fn();commit(true)}
      return b
    }
    button('＋行',()=>{
      rows.splice(Math.max(2,y+2),0,{left:'|',cells:Array(width).fill('  '),right:'|'})
    })
    button('＋列',()=>{
      for(const [i,row] of rows.entries()) {
        while(row.cells.length<width) row.cells.push(i===1?' --- ':'  ')
        row.cells.splice(x+1,0,i===1?' --- ':'  ')
        if(!row.left && !row.cells[0].trim()) row.left='|'
        if(!row.right && !row.cells.at(-1).trim()) row.right='|'
      }
    })
    const remove=button('删行',()=>{if(y>0) rows.splice(y+1,1)},!y)
    button('删列',()=>{
      for(const row of rows) {
        row.cells.splice(x,1)
        if(!row.cells.length) row.cells.push('  ')
        row.left ||= '|'
        row.right ||= '|'
      }
    },width<2)
    for(const [label,value] of [['左对齐',':---'],['居中',':---:'],['右对齐','---:']])
      button(label,()=>setCell(rows[1],x,value))
    const fields=[]
    body.forEach((row,i)=>{
      const tr=table.insertRow()
      for(let j=0;j<width;j++) {
        const cell=document.createElement(i?'td':'th')
        const field=cell.appendChild(document.createElement('input'))
        field.type='text'
        field.setAttribute('aria-label',`第${i+1}行第${j+1}列`)
        field.value=plain(row.cells[j]??'')
        field.style.textAlign=alignment(rows[1].cells[j])
        field.onfocus=()=>{
          x=j; y=i; remove.disabled=i===0
          for(const el of table.querySelectorAll('.mt-selected')) el.classList.remove('mt-selected')
          cell.classList.add('mt-selected')
        }
        field.oninput=()=>{
          setCell(row,j,field.value)
          if(!row.left && j===0 && !field.value.trim()) row.left='|'
          if(!row.right && j===width-1 && !field.value.trim()) row.right='|'
          commit()
        }
        field.onkeydown=e=>{
          if(e.isComposing) return
          if(e.key==='Escape') { view.focus(); return }
          if(e.key!=='Tab' && e.key!=='Enter') return
          const next=fields[i*width+j+(e.shiftKey?-1:1)*(e.key==='Tab'?1:width)]
          if(next) { e.preventDefault(); next.focus(); next.select() }
        }
        cell.onclick=()=>field.focus()
        fields.push(field)
        tr.append(cell)
      }
    })
    return root
  }
}
