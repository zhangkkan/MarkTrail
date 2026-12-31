// Include installed dependencies conservatively, even if a bundle tree-shakes some out.
import fs from 'node:fs'
import path from 'node:path'
const lock=JSON.parse(fs.readFileSync('package-lock.json','utf8'))
const notices=['MarkTrail — third-party notices','Includes installed npm runtime dependencies. Build tools are omitted.']
for(const [dir,entry] of Object.entries(lock.packages).sort(([a],[b])=>a.localeCompare(b,'en'))) {
  if(!dir || /node_modules\/(?:@esbuild\/|esbuild$)/.test(dir)) continue
  if(!fs.existsSync(dir) && entry.optional) continue
  const {name,version}=JSON.parse(fs.readFileSync(path.join(dir,'package.json'),'utf8'))
  if(version!==entry.version) throw Error('Run npm ci to restore '+dir)
  const files=fs.readdirSync(dir).filter(f=>/^(licen[cs]e|notice|copying)([.-]|$)/i.test(f))
  if(!files.length) throw Error('Missing notice for '+dir)
  notices.push('='.repeat(70),name+' '+version+' ('+(entry.license ?? 'see bundled license')+')')
  for(const file of files) notices.push(fs.readFileSync(path.join(dir,file),'utf8').trim())
}
fs.writeFileSync(process.argv[2],notices.join('\n\n')+'\n')
