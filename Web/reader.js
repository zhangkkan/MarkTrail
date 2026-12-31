const article = document.querySelector('article')
const md = markdownit({
  html:false,
  highlight(code, lang) {
    if (!hljs.getLanguage(lang)) return ''
    return '<pre><code class="hljs">' + hljs.highlight(code,{language:lang}).value + '</code></pre>'
  }
})
const imageRule = md.renderer.rules.image
md.renderer.rules.image = (tokens,i,opts,env,self) => {
  const token = tokens[i]
  const src = token.attrGet('src')
  if (/^(?:[a-z]+:|\/\/)/i.test(src)) return md.utils.escapeHtml(token.content)
  token.attrSet('src',new URL(src,env.base).href)
  return imageRule(tokens,i,opts,env,self)
}
md.core.ruler.after('inline','tasks',state=>{
  const tokens = state.tokens
  tokens.forEach((token,i)=>{
    if(token.type!=='inline'||tokens[i-2]?.type!=='list_item_open') return
    const first = token.children[0]
    if(first?.type!=='text'||!/^\[[ xX]\]\s/.test(first.content)) return
    const box = new state.Token('html_inline','',0)
    box.content = '<input type="checkbox" disabled '+(first.content[1]===' '?'':'checked')+'> '
    first.content = first.content.slice(4)
    token.children.unshift(box)
  })
})
let version=0, library, queue=Promise.resolve(), current
const dark=matchMedia('(prefers-color-scheme: dark)')
function diagrams(id,top){
  const blocks = [...article.querySelectorAll('code.language-mermaid')]
  if(!blocks.length) return
  library ??= new Promise((resolve,reject)=>{
    const script=document.createElement('script')
    script.src='mermaid.min.js'
    script.onload=resolve
    script.onerror=reject
    document.head.append(script)
  })
  queue=queue.then(async()=>{
    await library
    if(version!==id) return
    mermaid.initialize({startOnLoad:false,securityLevel:'strict',theme:dark.matches?'dark':'default',suppressErrorRendering:true})
    for(const [i,block] of blocks.entries()){
      if(version!==id) return
      try{
        const {svg}=await mermaid.render('graph'+id+'x'+i,block.textContent)
        const div=document.createElement('div')
        div.className='diagram'
        div.innerHTML=svg
        block.parentNode.replaceWith(div)
      }catch(e){block.title=String(e)}
    }
    if(version===id && scrollY===0) scrollTo(0,top)
  }).catch(console.error)
}
function heading(tokens){
  const h=tokens.findIndex(t=>t.type==='heading_open'&&t.tag==='h1')
  return h<0?'':tokens[h+1].children.map(t=>t.content).join('').trim()
}
function render(source,base,keep){
  const top=keep?scrollY:0
  current={source,base}
  const env={base}
  const tokens=md.parse(source,env)
  article.innerHTML=md.renderer.render(tokens,md.options,env)
  const used=new Set()
  for(const el of article.querySelectorAll('h1,h2,h3,h4,h5,h6')){
    const slug=el.textContent.toLowerCase().trim().replace(/[^\p{L}\p{N}\s_-]/gu,'').replace(/\s/g,'-')
    let name=slug,n=0
    while(used.has(name)) name=slug+'-'+(++n)
    el.id=name
    used.add(name)
  }
  scrollTo(0,top)
  diagrams(++version,top)
  return heading(tokens)
}
dark.onchange=()=>{if(current) render(current.source,current.base,true)}
article.onclick=e=>{
  const link=e.target.closest('a')
  if(!link)return
  e.preventDefault()
  const href=link.getAttribute('href')
  if(href.startsWith('#')) document.getElementById(decodeURIComponent(href.slice(1)))?.scrollIntoView()
  else window.webkit.messageHandlers.link.postMessage(href)
}
