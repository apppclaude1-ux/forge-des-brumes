"use strict";
const http=require("node:http");
const fs=require("node:fs");
const path=require("node:path");
const root=path.resolve(process.argv[2]||".");const port=Number(process.argv[3]||8895);
const types={".html":"text/html; charset=utf-8",".css":"text/css",".js":"text/javascript",".webm":"video/webm",".webp":"image/webp"};
http.createServer((req,res)=>{
 let name;
 try {name=decodeURIComponent(new URL(req.url,"http://127.0.0.1").pathname)}
 catch {res.writeHead(400).end();return}
 if(name.endsWith("/"))name+="index.html";
 const file=path.resolve(root,"."+name);
 if(!file.startsWith(root+path.sep)){res.writeHead(403).end();return}
 fs.stat(file,(error,stat)=>{
  if(error||!stat.isFile()){res.writeHead(404).end();return}
  let start=0,end=stat.size-1,status=200;
  const headers={"Content-Type":types[path.extname(file)]||"application/octet-stream","Accept-Ranges":"bytes"};
  if(req.headers.range){
    const match=/^bytes=(\d+)-(\d*)$/.exec(req.headers.range);
    if(!match){res.writeHead(416,{"Content-Range":"bytes */"+stat.size}).end();return}
    start=Number(match[1]);end=Math.min(match[2]?Number(match[2]):end,end);
    if(start>end){res.writeHead(416,{"Content-Range":"bytes */"+stat.size}).end();return}
    status=206;headers["Content-Range"]="bytes "+start+"-"+end+"/"+stat.size;
  }
  headers["Content-Length"]=end-start+1;
  res.writeHead(status,headers);
  if(req.method==="HEAD"){res.end();return}
  fs.createReadStream(file,{start,end}).pipe(res);
 });
}).listen(port,"127.0.0.1");
