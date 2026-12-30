local a={cache={}::any}do do local function __modImpl()
local b={}

local c=8
local d=1000
local e=2000000
local f=100
local g={["\n"]="\\n",["\r"]="\\r",["\t"]="\\t",['"']='\\"',["\\"]="\\\\"}

local h

local function escape(i)
return g[i]or string.format("\\x%02X",string.byte(i))
end


function b.clean(i)
local j,k=utf8.len(i)
if j then return i end

local l,m={},1
while k do
table.insert(l,string.sub(i,m,k-1))
table.insert(l,escape(string.sub(i,k,k)))
m=k+1
j,k=utf8.len(i,m)
end
table.insert(l,string.sub(i,m))
return table.concat(l)
end


function b.cut(i,j)
if#i<=j then return i,""end

local k=j
while k>0 and bit32.band(string.byte(i,k+1),0xC0)==0x80 do k-=1 end
return string.sub(i,1,k),"...(+"..(#i-k).." bytes)"
end

local function quote(i,j)
local k,l=b.cut(i,j.maxString)
return'"'..b.clean((string.gsub(k,'[%c"\\]',escape)))..'"'..l
end

local function toFloat(i)
return(string.unpack("f",string.pack("f",i)))
end

local function number(i)
if i~=i then return"nan"end
if math.abs(i)==math.huge then return if i>0 then"math.huge"else"-math.huge"end
if i%1==0 and math.abs(i)<9223372036854776E3 then return string.format("%d",i)end
if toFloat(i)~=i then return string.format("%.14g",i)end


local j=string.format("%.7g",i)
return if toFloat(tonumber(j))==i then j else string.format("%.9g",i)
end

local function instance(i)
local j=i:GetFullName()
if i==game then
j="game"
elseif not i:IsDescendantOf(game)then
j..=", not in the game"
end
return"<"..i.ClassName.." "..b.clean(j)..">"
end

local function cframe(i)
local j,k,l=i:ToOrientation()
local m="CFrame("..number(i.X)..", "..number(i.Y)..", "..number(i.Z)
local n={}
for o,p in{j,k,l}do n[o]=number(math.round(math.deg(p)*100)/100)end
local o=table.concat(n,", ")
return m..(if o=="0, 0, 0"then")"else"; degrees "..o..")")
end

local function other(i,j)
if j=="Instance"then return instance(i)end
if j=="CFrame"then return cframe(i)end
if j=="EnumItem"or j=="Enum"then return tostring(i)end
if j=="thread"then return"<thread "..coroutine.status(i)..">"end
if j=="buffer"then return"<buffer "..buffer.len(i).." bytes>"end
if j=="function"then
local k,l,m=debug.info(i,"sln")
local n=if k=="[C]"then k else k..":"..l
return"<function "..(if m and m~=""then m.." "else"")..b.clean(n)..">"
end

local k=string.gsub(tostring(i),"%-?%d+%.%d+[eE]?[%-+]?%d*",function(k)
return number(tonumber(k)or 0)
end)
return j.."("..b.clean(k)..")"
end

local function compareKeys(i,j)
local k,l=type(i),type(j)
if k~=l then return k<l end
if k=="number"or k=="string"then return i<j end
return tostring(i)<tostring(j)
end


local function encodeTable(i,j,k)
if j.open[i]then return"<cycle>"end
if next(i)==nil then return"{}"end
if k>=c then return"<table>"end
j.open[i]=true

local l,m,n={},{},0
local o=rawlen(i)
for p=1,math.min(o,d)do
table.insert(l,h(rawget(i,p),j,k+1))
end
n=o-#l
for p in next,i do
if type(p)=="number"and p%1==0 and p>=1 and p<=o then continue end
if#l+#m<d then
table.insert(m,p)
else
n+=1
end
end
table.sort(m,compareKeys)
for p,q in m do
local r=if type(q)=="string"and string.find(q,"^[%a_][%w_]*$")
then q
else"["..h(q,j,c).."]"
table.insert(l,r.." = "..h(rawget(i,q),j,k+1))
end
if n>0 then table.insert(l,"<"..n.." more>")end
j.open[i]=nil

local p="{"..table.concat(l,", ").."}"
if#p<=f and not string.find(p,"\n",1,true)then return p end
return"{\n  "..string.gsub(table.concat(l,",\n"),"\n","\n  ").."\n}"
end

function h(i,j,k)
if j.size>e then return"<cut>"end

local l=typeof(i)
local m
if l=="table"then return encodeTable(i,j,k)end
if l=="string"then
m=quote(i,j)
elseif l=="number"then
m=number(i)
elseif l=="nil"or l=="boolean"then
m=tostring(i)
else
local n,o=pcall(other,i,l)
m=if n then o else"<"..l..">"
end
j.size+=#m
return m
end

local function newState(i)
return{maxString=i or 500,size=0,open={}}
end

function b.value(i,j)
return h(i,newState(j),0)
end


function b.values(i,j)
local k=newState(j)
if i.n==0 then return"no value returned"end
if i.n==1 and type(i[1])=="string"and string.find(i[1],"\n",1,true)then
local l,m=b.cut(i[1],k.maxString)
return b.clean(l)..m
end

local l={}
for m=1,i.n do l[m]=h(i[m],k,0)end
local m=table.concat(l,", ")
return if#m<=f and not string.find(m,"\n",1,true)then m else table.concat(l,",\n")
end

return b end function a.a():typeof(__modImpl())local b=a.cache.a if not b then b={c=__modImpl()}a.cache.a=b end return b.c end end do local function __modImpl()


local b=10

local function walk(c,d,e)
for f,g in c:GetChildren()do
local h=g.Name
if h==d then return g end
if h==""or string.sub(d,1,#h+1)~=h.."."then continue end


local i=string.sub(d,#h+2)
if#i<#e.rest then
e.instance,e.rest=g,i
end
local j=walk(g,i,e)
if j then return j end
end
return nil
end

return function(c)
local d,e=loadstring("return "..c,"=path")
if d then
local f,g=pcall(d)
if f and typeof(g)=="Instance"then return g end
e=if f then"it is a "..typeof(g)..", not an Instance"else g
end

local f=string.gsub(c,"^game%.","")
local g={instance=game,rest=f}
local h=walk(game,f,g)
if h then return h end
if string.find(c,"[%(%[:]")then
error("Cannot evaluate '"..c.."': "..tostring(e),0)
end

local i={}
for j,k in g.instance:GetChildren()do
if#i>=b then break end
if not table.find(i,k.Name)then table.insert(i,k.Name)end
end
local j=if g.instance==game then"game"else g.instance:GetFullName()
error("No '"..g.rest.."' in "..j..". Its children: "..table.concat(i,", "),0)
end end function a.b():typeof(__modImpl())local b=a.cache.b if not b then b={c=__modImpl()}a.cache.b=b end return b.c end end do local function __modImpl()


local b=a.a()

local c=500
local d=20000
local e=500

local function age(f)
if f<120 then return math.round(f).."s ago"end
if f<7200 then return math.round(f/60).."m ago"end
return math.round(f/3600).."h ago"
end


return function(f)
local g={lines={},count=0}


function g.Recorder(h,i,j)
return function(...)
local k=table.pack(...)
for l=1,k.n do k[l]=tostring(k[l])end
h.count+=1
h.lines[h.count]={
level=i,
text=string.sub(table.concat(k," "),1,d),
timestamp=f(),
}
h.lines[h.count-c]=nil
return j(...)
end
end


function g.Since(h,i)
local j={}
for k=math.max(i,h.count-c)+1,h.count do
table.insert(j,h.lines[k].text)
end
return table.concat(j,"\n")
end


function g.Report(h,i,j)
local k=if j.filter then string.lower(j.filter)else""
local l,m,n,o=0,{},{},{}
local function add(p,q,r)
if j.level and p~=j.level then return end
if j.sinceSeconds and f()-r>j.sinceSeconds then return end
if k~=""and not string.find(string.lower(q),k,1,true)then return end

l+=1
m[p]=(m[p]or 0)+1
local s=n[p..q]
if not s then
s={level=p,text=q,count=0,timestamp=r}
n[p..q]=s
table.insert(o,s)
end
s.count+=1
s.order=l
s.timestamp=math.max(s.timestamp,r)
end
for p,q in i do
local r=string.gsub(q.message,"%s*Stack Begin%s*Stack End%s*$","")
add(string.sub(q.messageType.Name,8),r,q.timestamp)
end
for p=math.max(0,h.count-c)+1,h.count do
local q=h.lines[p]
add(q.level,q.text,q.timestamp)
end

if l==0 then return"0 lines."end
if j.summaryOnly then
local p={}
for q,r in m do table.insert(p,r.." "..q)end
table.sort(p,function(q,r)return string.match(q,"%a+")<string.match(r,"%a+")end)
return l.." lines: "..table.concat(p,", ").."."
end

table.sort(o,function(p,q)
if j.oldestFirst then p,q=q,p end
if p.timestamp~=q.timestamp then return p.timestamp>q.timestamp end
return p.order>q.order
end)
local p={}
for q=1,math.min(j.limit,#o)do
local r=o[q]
local s,t=b.cut(r.text,e)
local u=if r.count>1 then" x"..r.count else""
table.insert(p,"["..r.level..u..", "..age(f()-r.timestamp).."] "..s..t)
end
local q=if#p<2 then""elseif j.oldestFirst then", oldest first"else", newest first"
local r=if l>#o then" ("..l.." with repeats)"else""
return#p.." of "..#o.." lines"..q..r..":\n"..table.concat(p,"\n")
end

return g
end end function a.c():typeof(__modImpl())local b=a.cache.c if not b then b={c=__modImpl()}a.cache.c=b end return b.c end end do local function __modImpl()

return function(b)
local c=b.HttpService
local d=b.BridgeURL
local e=b.WebSocketAvailable
local f=b.GetRegistrationInfo
local g=b.GuiService
local h=b.Encode
local i=5
local j=5
local k=5
local l=20
local m=30
local n=3
local o=300
local p=5
local q={webSocketFailures=0,httpOnlyUntil=0}


local r={};do
r.__index=r

function r.BindToType(s,t,u)
s.Callbacks[t]=u
end



function r.HandleMessage(s,t)
local u=s.Callbacks[t.type]
local v={}
if u then
local w,x,y=pcall(u,t)
if not w then
v.error=tostring(x)
else
v.output=if type(x)=="string"then x else h.values{x,n=1}
for z,A in y or{}do v[z]=A end
end
else
v.error="This connector does not know '"..tostring(t.type).."'. Load the current connector.luau."
end


local w,x=pcall(g.GetErrorMessage,g)
if w and x~=""then v.gameError=x end
for y,z in v do v[y]=h.clean(tostring(z))end
v.id=t.id
return v
end

function r.IsAlive(s)
local t
task.spawn(function()
local u,v=pcall(request,{Url="http://"..d.."/api/server-info",Method="GET"})
t=u and v.StatusCode==200
end)

local u=os.clock()+5
while t==nil and os.clock()<u do task.wait(0.05)end
return t==true
end
end


local s=setmetatable({},{__index=r});do
s.__index=s

function s.new(t)
local u=setmetatable({},s)


local v
local w=task.spawn(function()
local w,x=pcall(function()
return WebSocket.connect("ws://"..d)
end)
if w then
v=x
end
end)

local x=os.clock()
repeat
task.wait(0.05)
until v~=nil or os.clock()-x>i

if v==nil then
pcall(task.cancel,w)
error("WebSocket connection timed out after "..i.." seconds")
end

u.WebSocket=v
u.Connected=true
u.Callbacks={}
u.ClientId=nil
u.Transport="ws"
u.ConnectedAt=os.clock()
u.LastReceivedAt=os.clock()
u.HeartbeatSupported=false
t(u)


u.MessageConnection=u.WebSocket.OnMessage:Connect(function(y)
u.LastReceivedAt=os.clock()

local z,A=pcall(c.JSONDecode,c,y)
if not z or type(A)~="table"then
return
end

if A.type=="registered"then
u.ClientId=A.clientId
return
end

if A.type=="pong"then
u.HeartbeatSupported=true
return
end

task.spawn(function()
u:Send(u:HandleMessage(A))
end)
end)


u.CloseConnection=u.WebSocket.OnClose:Connect(function()
u.Connected=false
end)


if not u:Send(f())then
u:Close()
error"Failed to send WebSocket registration."
end

local y=os.clock()
repeat
task.wait(0.05)
until(
u.ClientId~=nil or
not u.Connected or
os.clock()-y>j
)

if u.ClientId==nil then
u:Close()
error"WebSocket registration was not acknowledged."
end


u.HeartbeatThread=task.spawn(function()
local z=0
while u.Connected do
task.wait(k)
if not u.Connected then
break
end

if not u:Send{type="ping"}then
u.Connected=false
break
end

if u.HeartbeatSupported then
if os.clock()-u.LastReceivedAt>l then
u.Connected=false
break
end
elseif os.clock()-u.LastReceivedAt>l then
if u:IsAlive()then
z=0
else
z+=1
if z>=3 then
u.Connected=false
break
end
end
end
end
end)

return u
end

function s.Send(t,u)
if not t.Connected then
return false
end

local v,w=pcall(c.JSONEncode,c,u)
if not v then
return false
end

local x=pcall(function()
t.WebSocket:Send(w)
end)
if not x then
t.Connected=false
end

return x
end

function s.Close(t)
t.Connected=false

if t.HeartbeatThread and coroutine.running()~=t.HeartbeatThread then
pcall(task.cancel,t.HeartbeatThread)
end

if t.MessageConnection then
pcall(function()
t.MessageConnection:Disconnect()
end)
end

if t.CloseConnection then
pcall(function()
t.CloseConnection:Disconnect()
end)
end

pcall(function()
t.WebSocket:Close()
end)
end

end


local t=setmetatable({},{__index=r});do
t.__index=t

function t.new(u)
local v=setmetatable({},t)

v.Connected=true
v.Callbacks={}
v.PollInterval=0.1
v.ClientId=nil
v.Transport="http"
u(v)

if not v:Register()then
v.Connected=false
error"Failed to register with the bridge server over HTTP."
end


v.PollThread=task.spawn(function()
local w=0

while v.Connected do
local x=false
local y,z=pcall(function()
local y=request{
Url="http://"..d.."/poll?clientId="..c:UrlEncode(v.ClientId),
Method="GET"
}

if y.StatusCode~=204 and y.StatusCode~=200 then
return y.StatusCode
end

if y.Body and y.Body~=""then
local z=c:JSONDecode(y.Body)
local A={}
if typeof(z)=="table"and z.type==nil and#z>0 then
A=z
elseif typeof(z)=="table"and z.type~=nil then
A={z}
end

for B,C in ipairs(A)do
x=true
task.spawn(function()
v:Respond(v:HandleMessage(C))
end)
end
end

return y.StatusCode
end)

if y and(z==200 or z==204)then
w=0
elseif y and z==404 then
v.Connected=false
break
else
w+=1
if w>=p then
v.Connected=false
break
end

task.wait(math.min(0.25*2^w,4))
end

if v.RetryWebSocketAt and os.clock()>=v.RetryWebSocketAt then
v.Connected=false
break
end

if not x then
task.wait(v.PollInterval)
end
end
end)

return v
end

function t.Register(u)
local v,w=pcall(function()
local v=request{
Url="http://"..d.."/register",
Method="POST",
Headers={["Content-Type"]="application/json"},
Body=c:JSONEncode(f()),
}
if v.StatusCode~=200 or not v.Body then
return nil
end

local w=c:JSONDecode(v.Body)
if type(w)~="table"or type(w.clientId)~="string"then
return nil
end

return w.clientId
end)

if not v or w==nil then
return false
end

u.ClientId=w
return true
end

function t.Respond(u,v)
local w=c:JSONEncode(v)

for x=1,3 do
local y,z=pcall(request,{
Url="http://"..d.."/respond",
Method="POST",
Headers={["Content-Type"]="application/json"},
Body=w,
})
if y and type(z)=="table"and z.StatusCode==200 then
return true
end

task.wait(0.25*x)
end

return false
end

function t.Close(u)
u.Connected=false
end
end


local function CanUseWebSocket()
return e and os.clock()>=q.httpOnlyUntil
end

local function RecordWebSocketFailure()
q.webSocketFailures+=1

if q.webSocketFailures>=n then
q.webSocketFailures=0
q.httpOnlyUntil=os.clock()+o
end
end

local function RecordBridgeEnded(u)
if u.Transport~="ws"then
return
end

if os.clock()-u.ConnectedAt<m then
RecordWebSocketFailure()
else
q.webSocketFailures=0
end
end


local function CreateBridge(u)

assert(r:IsAlive(),"The server is off.")

if CanUseWebSocket()then
local v,w=pcall(s.new,u)
if v then
return w
end

RecordWebSocketFailure()
end

local v=t.new(u)
if e then
v.RetryWebSocketAt=math.max(q.httpOnlyUntil,os.clock()+60)
end

return v
end

return{
CreateBridge=CreateBridge,
RecordBridgeEnded=RecordBridgeEnded,
}
end end function a.d():typeof(__modImpl())local b=a.cache.d if not b then b={c=__modImpl()}a.cache.d=b end return b.c end end do local function __modImpl()

local b={}
b.__index=b

function b.new(c)
local d=setmetatable(c,b)
d.Queue={}
d.QueueHead=1
d.QueueTail=0
d.ActiveWorkers=0
d.ManagerGeneration=0
d.IsDestroyed=false
d.TaskLibrary=c.TaskLibrary or task
d:Reset()
return d
end

function b.QueueOperation(c,...)
if c.IsDestroyed then return end
c.QueueTail+=1
c.Queue[c.QueueTail]=table.pack(...)
c:DrainQueue()
end

function b.DrainQueue(c,d)
if c.IsDestroyed then return end
if d~=nil and c.ManagerGeneration~=d then return end

local e=c.ManagerGeneration
while c.ActiveWorkers<c.MaxConcurrent and c.QueueHead<=c.QueueTail do
local f=c.Queue[c.QueueHead]
c.Queue[c.QueueHead]=nil
c.QueueHead+=1
if not f then continue end

c.ActiveWorkers+=1
c.TaskLibrary.defer(function()
local g=f
while g do
if not c.IsDestroyed and c.ManagerGeneration==e then
local h,i=pcall(
c.MainCallback,
table.unpack(g,1,g.n)
)
if not h then
if c.OnError then
pcall(
c.OnError,
i,
table.unpack(g,1,g.n)
)
end
end
end

if c.IsDestroyed or c.ManagerGeneration~=e or c.ActiveWorkers>c.MaxConcurrent then
break
end

if c.QueueHead<=c.QueueTail then
g=c.Queue[c.QueueHead]
c.Queue[c.QueueHead]=nil
c.QueueHead+=1
else
g=nil
end
end



c.ActiveWorkers=math.max(0,c.ActiveWorkers-1)
c:DrainQueue()
end)
end
end

function b.Reset(c)
if c.IsDestroyed then return end
c.Queue={}
c.QueueHead=1
c.QueueTail=0
c.ManagerGeneration+=1
c:DrainQueue()
end

function b.SetMaxConcurrent(c,d)
c.MaxConcurrent=math.max(1,math.floor(tonumber(d)or 1))
c:DrainQueue()
end

function b.Destroy(c)
if c.IsDestroyed then return end
c.IsDestroyed=true
table.clear(c.Queue)
c.QueueHead=1
c.QueueTail=0
end

b.Stop=b.Destroy

return b end function a.e():typeof(__modImpl())local b=a.cache.e if not b then b={c=__modImpl()}a.cache.e=b end return b.c end end do local function __modImpl()

local b={}
b.__index=b

local c={
mapped=true,
failed=true,
}

local d={
queued={mapping=true,deferred=true,awaiting_upload=true,failed=true,removed=true},
mapping={queued=true,deferred=true,awaiting_upload=true,failed=true,removed=true},
deferred={queued=true,awaiting_upload=true,failed=true,removed=true},
awaiting_upload={mapped=true,failed=true,removed=true},
mapped={removed=true},
failed={queued=true,removed=true},
removed={},
}

function b.new()
return setmetatable({
jobs={},
instances=setmetatable({},{__mode="v"}),
total=0,
processed=0,
skipped=0,
disabled=false,
statusDirty=false,
clientId=nil,
workers=nil,
configuredWorkers=0,
currentWorkers=0,
successesSinceWorkerAdjustment=0,
descendantConnection=nil,
initialScanRunning=false,
initialScanFinished=false,
generation=0,
session=nil,
stateVersion=0,
upload={
queue={},
head=1,
tail=0,
bytes=0,
thread=nil,
},
bridge=nil,
sourceCacheByHash={},
sourceCacheCheckedByHash={},
scriptHashByDebugId={},
},b)
end

function b.IsActiveSession(e,f,g,h)
return(
e.session==f and
e.generation==g and
e.clientId==h
)
end

function b.IsFinished(e,f)
local g=f==nil and e.processed or f
return e.disabled or(
e.initialScanFinished and
g>=e.total
)
end

function b.Reset(e,f,g)
e.generation+=1
e.session=g
e.stateVersion=0
e.currentWorkers=e.configuredWorkers
e.successesSinceWorkerAdjustment=0
e.jobs={}
e.instances=setmetatable({},{__mode="v"})
e.total=0
e.processed=0
e.skipped=0
e.statusDirty=true
e.disabled=false
e.clientId=f
e.scriptHashByDebugId={}
e.sourceCacheByHash={}
e.sourceCacheCheckedByHash={}
e.initialScanRunning=false
e.initialScanFinished=false
end

function b.EnsureJob(e,f)
local g=e.jobs[f]
if g then return g,false end

g={debugId=f,generation=e.generation}
e.jobs[f]=g
e.total+=1
e.stateVersion+=1
e.statusDirty=true
return g,true
end

function b.TrackJob(e,f)
local g=e.jobs[f]
if g and g.state~="failed"then return nil end

if not g then
g=e:EnsureJob(f)
else
g.generation=e.generation
end
g.mappingAttempts=0
e:SetJobState(g,"queued")
return g
end

function b.TryStartMapping(e,f)
if e.jobs[f.debugId]~=f or f.generation~=e.generation then return false end
if f.state~="queued"then return false end
e:SetJobState(f,"mapping")
return true
end

function b.CanDeferScanJob(e,f,g)
return(
f~=nil and
f.generation==g and
g==e.generation and
f.state=="queued"
)
end

function b.SetJobState(e,f,g)
local h=f.state
if h==g then return false end
if h~=nil and not d[h][g]then
error("Invalid script mapping transition: "..tostring(h).." -> "..tostring(g))
end

if h=="mapped"then
e.processed=math.max(0,e.processed-1)
elseif h=="failed"then
e.processed=math.max(0,e.processed-1)
e.skipped=math.max(0,e.skipped-1)
end

if g=="mapped"then
e.processed+=1
elseif g=="failed"then
e.processed+=1
e.skipped+=1
elseif g=="removed"then
e.total=math.max(0,e.total-1)
end

f.state=g
if c[h]or c[g]or g=="removed"then
e.stateVersion+=1
e.statusDirty=true
end
return true
end

return b end function a.f():typeof(__modImpl())local b=a.cache.f if not b then b={c=__modImpl()}a.cache.f=b end return b.c end end do local function __modImpl()

local b={}
b.__index=b
local c=0

function b.new(d,e,f)
local g=math.max(0,math.floor(tonumber(e)or 0))
local h=math.max(g,c+1)
c=h
return setmetatable({
id=d,
startedAt=h,
generation=f,
revision=0,
started=false,
},b)
end

function b.NextRevision(d)
d.revision+=1
return d.revision
end

function b.MarkStarted(d)
d.started=true
end

return b end function a.g():typeof(__modImpl())local b=a.cache.g if not b then b={c=__modImpl()}a.cache.g=b end return b.c end end do local function __modImpl()

local b={}

function b.CanAttemptBuiltIn(c,d,e)
return(
c.builtinAttempted~=true and
c.builtinDisabled~=true and
d<=e
)
end

function b.MarkBuiltInAttempted(c)
c.builtinAttempted=true
end

function b.DisableBuiltIn(c)
c.builtinAttempted=true
c.builtinDisabled=true
c.useDirectBuiltin=false
end

return b end function a.h():typeof(__modImpl())local b=a.cache.h if not b then b={c=__modImpl()}a.cache.h=b end return b.c end end do local function __modImpl()

local b=a.h()

local c={}

function c.MaterializeServerFallback(d,e)
b.DisableBuiltIn(d)
if type(d.bytecode)=="string"then
return true
end

local f,g=e()
if not f then
return false,g
end

d.bytecode=g
return true
end

return c end function a.i():typeof(__modImpl())local b=a.cache.i if not b then b={c=__modImpl()}a.cache.i=b end return b.c end end do local function __modImpl()

local b={}
b.__index=b

function b.new(c,d)
c.configuredWorkers=d
c.currentWorkers=d
return setmetatable({pipeline=c},b)
end

function b.Reduce(c)
local d=c.pipeline
local e=math.max(4,math.floor(d.currentWorkers/2))
if e>=d.currentWorkers then return end

d.currentWorkers=e
d.successesSinceWorkerAdjustment=0
if d.workers then
d.workers:SetMaxConcurrent(e)
end
end

function b.RecordSuccess(c)
local d=c.pipeline
if d.currentWorkers>=d.configuredWorkers then return end

d.successesSinceWorkerAdjustment+=1
if d.successesSinceWorkerAdjustment<100 then return end

d.successesSinceWorkerAdjustment=0
d.currentWorkers+=1
if d.workers then
d.workers:SetMaxConcurrent(d.currentWorkers)
end
end

return b end function a.j():typeof(__modImpl())local b=a.cache.j if not b then b={c=__modImpl()}a.cache.j=b end return b.c end end do local function __modImpl()

local b={}
b.__index=b

function b.new(c,d)
d=d or{}
return setmetatable({
pipeline=c,
clock=d.Clock or os.clock,
taskLibrary=d.TaskLibrary or task,
intervalSeconds=d.IntervalSeconds or 30,
maxDelaySeconds=d.MaxDelaySeconds or 300,
batchSize=d.BatchSize or 8,
thread=nil,
},b)
end

function b.Schedule(c,d)
local e=math.max(0,d.resyncRounds or 0)
local f=math.min(
c.intervalSeconds*(2^e),
c.maxDelaySeconds
)
d.nextResyncAt=c.clock()+f
end

function b.Cancel(c,d)
d.nextResyncAt=nil
d.resyncRounds=nil
end

function b.Defer(c,d)
d.nextResyncAt=c.clock()+c.intervalSeconds
end

function b.GetDue(c,d)
d=d or c.clock()
local e={}
for f,g in c.pipeline.jobs do
if(
g.generation==c.pipeline.generation and
g.state=="failed"and
type(g.nextResyncAt)=="number"and
g.nextResyncAt<=d
)then
table.insert(e,g)
end
end

table.sort(e,function(f,g)
if f.nextResyncAt==g.nextResyncAt then
return f.debugId<g.debugId
end
return f.nextResyncAt<g.nextResyncAt
end)
while#e>c.batchSize do
table.remove(e)
end
return e
end

function b.Claim(c,d,e)
e=e or c.clock()
if c.pipeline.jobs[d.debugId]~=d then return false end
if d.generation~=c.pipeline.generation or d.state~="failed"then return false end
if type(d.nextResyncAt)~="number"or d.nextResyncAt>e then return false end

d.resyncRounds=(d.resyncRounds or 0)+1
d.nextResyncAt=nil
d.errorMessage=nil
return c.pipeline:TrackJob(d.debugId)==d
end

function b.Start(c,d)
if c.thread then return end
c.thread=c.taskLibrary.spawn(function()
while not c.pipeline.stopped do
c.taskLibrary.wait(c.intervalSeconds)
pcall(d)
end
end)
end

function b.ProcessDue(c,d,e)
for f,g in c:GetDue()do
local h,i=pcall(d,g)
if not h then
if e then
e(g,i)
else
c:Defer(g)
end
end
end
end

return b end function a.k():typeof(__modImpl())local b=a.cache.k if not b then b={c=__modImpl()}a.cache.k=b end return b.c end end do local function __modImpl()

local b={}
b.__index=b


function b.new(c,d)
return setmetatable({
pipeline=c,
failedResync=d,
},b)
end

function b.Publish(c)
c.pipeline.statusDirty=true
end

function b.MarkMapped(c,d,e)
local f=c.pipeline
local g=f.jobs[d]
if g and(g.state=="mapped"or g.state=="failed"or g.state=="removed")then
return false
end

if not g then
g=f:EnsureJob(d)
end

f:SetJobState(g,"mapped")
if c.failedResync then c.failedResync:Cancel(g)end
g.prepared=nil
g.script=nil
if e~=false then c:Publish()end
return true
end

function b.MarkFailed(c,d,e,f)
local g=c.pipeline
local h=g.jobs[d]
if h and(h.state=="mapped"or h.state=="failed"or h.state=="removed")then
return false
end

if not h then
h=g:EnsureJob(d)
end

g:SetJobState(h,"failed")
if c.failedResync then c.failedResync:Schedule(h)end
h.errorMessage=tostring(e or"unknown error")
h.prepared=nil
h.script=nil
if f~=false then c:Publish()end
return true
end

return b end function a.l():typeof(__modImpl())local b=a.cache.l if not b then b={c=__modImpl()}a.cache.l=b end return b.c end end do local function __modImpl()

return function(b)
local c=b.ScriptMappingPipeline
local d=b.HttpService
local e=b.BridgeURL
local f=b.JobStatus
local g=64
local h=8388608
local i=0.5
local j=5
local k=8

local function IsScriptMappingTransportReady(l)
return(
c.bridge~=nil and
c.bridge.Connected==true and
c.bridge.ClientId~=nil and
c.bridge.ClientId==l
)
end

local function UploadScriptSourceBatch(l,m)
if not l then return false end
if not IsScriptMappingTransportReady(l)then return false end
local n=c.generation
local o=c.session
if not o then return false end

local p={}
local q={}
for r,s in m or{}do
if s.kind=="remove"then
table.insert(q,s.debugId)
else
table.insert(p,{
debugId=s.debugId,
path=s.path,
source=s.source,
scriptHash=s.scriptHash,
})
end
end

local r=#p
local s=math.min(c.total,c.processed+r)
local t=c:IsFinished(s)
local u=o:NextRevision()

local v,w=pcall(request,{
Url="http://"..e.."/script-sources",
Method="POST",
Headers={
["Content-Type"]="application/json"
},
Body=d:JSONEncode{
clientId=l,
scripts=p,
removedScriptIds=q,
hasFinishedMapping=t,
sourcesToMap=c.total,
processedSources=s,
skippedSources=c.skipped,
mappingSessionId=o.id,
mappingSessionStartedAt=o.startedAt,
mappingRevision=u,
beginMappingSession=not o.started,
}
})

if not v or not w or w.StatusCode~=200 then return false,u end

if(
not c:IsActiveSession(o,n,l)
)then
return false,u,"stale_session"
end

local x=u
if type(w.Body)=="string"and w.Body~=""then
local y,z=pcall(function()
return d:JSONDecode(w.Body)
end)
if y and type(z)=="table"and type(z.acceptedMappingRevision)=="number"then
x=z.acceptedMappingRevision
end
end
if x~=u then return false,u end

o:MarkStarted()
return true,u
end

local function EnqueueScriptSourceUpload(l)
l.queuedBytes=if type(l.source)=="string"then#l.source else 0
c.upload.tail+=1
c.upload.queue[c.upload.tail]=l
c.upload.bytes+=l.queuedBytes
end

local function DequeueScriptSourceUpload()
if c.upload.head>c.upload.tail then return nil end
local l=c.upload.queue[c.upload.head]
c.upload.queue[c.upload.head]=nil
c.upload.head+=1
if l then c.upload.bytes=math.max(0,c.upload.bytes-(l.queuedBytes or 0))end
return l
end

local function ResetScriptSourceUploadQueue()
c.upload.queue={}
c.upload.head=1
c.upload.tail=0
c.upload.bytes=0
end

local function StartUploadQueue()
if c.upload.thread then return end

c.upload.thread=task.spawn(function()
while not c.stopped do
if not IsScriptMappingTransportReady(c.clientId)then
task.wait(i)
continue
end
if c.upload.head>c.upload.tail then
if c.statusDirty then
local l=c.stateVersion
local m=UploadScriptSourceBatch(
c.clientId,
{}
)
if m and c.stateVersion==l then
c.statusDirty=false
end
end
task.wait(i)
continue
end

local l={}
local m=0
while c.upload.head<=c.upload.tail and#l<g do
local n=c.upload.queue[c.upload.head]
local o=if n and type(n.source)=="string"then#n.source else 0
if#l>0 and m+o>h then break end

local p=DequeueScriptSourceUpload()
if not p then continue end
local q=c.jobs[p.debugId]
local r=p.generation==c.generation and q~=nil
local s=r and(
(p.kind=="source"and q.state=="awaiting_upload")or
(p.kind=="remove"and q.state=="removed")
)
if s then
table.insert(l,p)
m+=o
end
end
if#l==0 then continue end

local n=c.stateVersion
local o=UploadScriptSourceBatch(c.clientId,l)
if o then
local p=0
for q,r in l do
if r.kind=="source"and r.generation==c.generation then
if f:MarkMapped(r.debugId,false)then
p+=1
end
end
end
c.statusDirty=
c.stateVersion~=n+p
else
local p=false
for q=#l,1,-1 do
local r=l[q]
if r.generation~=c.generation then
continue
end

r.attempts=(r.attempts or 0)+1
if r.kind=="source"and r.attempts>=j then
p=f:MarkFailed(
r.debugId,
"Source upload failed after "..tostring(r.attempts).." attempts.",
false
)or p
else
EnqueueScriptSourceUpload(r)
end
end
if p then f:Publish()end
local q=l[1]and l[1].attempts or 1
task.wait(math.min(2^math.max(0,q-1),k))
end

task.wait()
end
end)
end

return{
EnqueueScriptSourceUpload=EnqueueScriptSourceUpload,
IsScriptMappingTransportReady=IsScriptMappingTransportReady,
ResetScriptSourceUploadQueue=ResetScriptSourceUploadQueue,
StartUploadQueue=StartUploadQueue,
UploadQueueMaxBytes=33554432,
}
end end function a.m():typeof(__modImpl())local b=a.cache.m if not b then b={c=__modImpl()}a.cache.m=b end return b.c end end do local function __modImpl()

return function(b)
local c=a.a()
local d=b.ScriptMappingPipeline
local e=b.HttpService
local f=b.BridgeURL
local g=b.StripDecompilerBanner
local h=b.base64_encode
local i=b.BuiltInDecompile
local j=b.GetScriptHash
local k=b.DecompilerAttemptState
local l=b.PreparedScript
local m=b.Concurrency
local n=256
local o=2
local p=3
local q=8
local r=65
local s=1024
local t={
providerId=nil,
expiresAt=0,
refreshToken=nil,
blockedBuiltinUntil=0,
}
local u={
startedAt=nil,
lastAt=nil,
samples=0,
lastReportAt=0,
revision=0,
}

local function RunWithTimeout(v,w)
local x=false
local y=false
local z

local A=task.spawn(function()
y,z=pcall(w)
x=true
end)

local B=os.clock()+v
while not x and os.clock()<B do
task.wait(0.05)
end

if not x then
pcall(task.cancel,A)
return false,"Timed out after "..tostring(v).."s."
end

if not y then
return false,z
end

return true,z
end

local function IsUnusableDecompiledSource(v)
if type(v)~="string"then
return true
end

local w=string.find(v,"%S")
if not w then
return true
end

local x=w+s-1
local y=string.lower(string.sub(v,w,x))

if string.find(y,"failed to decompile",1,true)then
return true
end

if string.find(y,"decompiler server not active",1,true)then
return true
end

if string.find(y,"decompiler is not active",1,true)then
return true
end

return false
end

local function RememberScriptSourceForHash(v,w)
if type(v)~="string"or v==""then return false end
if IsUnusableDecompiledSource(w)then return false end

d.sourceCacheByHash[v]=w
d.sourceCacheCheckedByHash[v]=true
return true
end

local function ReadScriptHash(v)
if type(j)~="function"then return nil end

local w,x=RunWithTimeout(o,function()
return j(v)
end)

if not w or type(x)~="string"or x==""then
return nil
end

return x
end

local function GetScriptHashForInstance(v)
local w=v:GetDebugId()
if d.scriptHashByDebugId[w]~=nil then
return d.scriptHashByDebugId[w]or nil
end

local x=ReadScriptHash(v)
d.scriptHashByDebugId[w]=x or false
return x
end

local function FetchCachedScriptSourceBatch(v,w)
if#w==0 then return true end

local x,y=pcall(request,{
Url="http://"..f.."/script-source-cache",
Method="POST",
Headers={
["Content-Type"]="application/json",Accept=
"application/json",
},
Body=e:JSONEncode{
clientId=v,
hashes=w,
},
})

if not x or type(y)~="table"or y.StatusCode~=200 or type(y.Body)~="string"then
return false
end

local z,A=pcall(function()
return e:JSONDecode(y.Body)
end)
if not z or type(A)~="table"or type(A.sources)~="table"then
return false
end

for B,C in ipairs(A.sources)do
if type(C)=="table"then
RememberScriptSourceForHash(C.scriptHash,C.source)
end
end

return true
end

local function FetchCachedScriptSources(v,w)
if type(request)~="function"then return end
if type(v)~="string"or v==""then return end
if type(w)~="table"then return end

local x={}
local y={}
local function flush()
local z=FetchCachedScriptSourceBatch(v,x)
if z then
for A,B in x do
d.sourceCacheCheckedByHash[B]=true
end
end
table.clear(x)
end

for z,A in ipairs(w)do
if(
type(A)=="string"and
A~=""and
not d.sourceCacheByHash[A]and
not d.sourceCacheCheckedByHash[A]and
not y[A]
)then
y[A]=true
table.insert(x,A)
if#x>=n then
flush()
end
end
end

flush()
end

local function ReadScriptBytecode(v)
local w,x=RunWithTimeout(p,function()
return getscriptbytecode(v)
end)
if not w or x==nil then
return false,x or"Failed to read script bytecode."
end
return true,x
end

local function TryBuiltInDecompile(v)
if type(i)~="function"then
return nil,0,"Executor built-in decompile is unavailable.",false
end

local w=os.clock()
local x,y=RunWithTimeout(q,function()
return i(v)
end)
local z=math.floor((os.clock()-w)*1000)
if not x then
local A=tostring(y or"Built-in decompile failed.")
return nil,z,A,string.find(A,"Timed out",1,true)~=nil
end
if type(y)~="string"or y==""or IsUnusableDecompiledSource(y)then
return nil,z,"Built-in decompile returned no source.",false
end


return c.clean(g(y)),z
end

local function IsActiveMappingContext(v,w)
return(
v==d.generation and
w~=nil and
w==d.clientId
)
end

local function RefreshDecompilerPlan(v,w,x)
w=w or d.generation
x=x or d.clientId
if not IsActiveMappingContext(w,x)then return nil end
local y=os.clock()
if not v and t.expiresAt>y then
return t.providerId
end
if t.refreshToken then
local z=y+2
repeat task.wait()until not t.refreshToken or os.clock()>=z
return t.providerId
end
if type(request)~="function"then return nil end

local z={}
t.refreshToken=z

local A,B=RunWithTimeout(5,function()
return request{
Url="http://"..f.."/decompile-plan?clientId="..e:UrlEncode(x),
Method="GET",
Headers={Accept=
"application/json",
},
}
end)
if t.refreshToken~=z then return nil end
t.refreshToken=nil
if not IsActiveMappingContext(w,x)then return nil end
if not A or type(B)~="table"or B.StatusCode~=200 or type(B.Body)~="string"then
t.providerId=nil
t.expiresAt=y+0.25
return nil
end

local C,D=pcall(function()
return e:JSONDecode(B.Body)
end)
if not C or type(D)~="table"then
t.providerId=nil
t.expiresAt=y+0.25
return nil
end

t.providerId=if type(D.providerId)=="string"then D.providerId else nil
local E=math.max(0.25,math.min((tonumber(D.ttlMs)or 1000)/1000,5))
t.expiresAt=os.clock()+E
return t.providerId
end

local function ShouldUseDirectBuiltIn(v,w,x)
if v~="builtin"then return false end
if t.blockedBuiltinUntil>os.clock()then return false end
return type(i)=="function"and RefreshDecompilerPlan(false,w,x)=="builtin"
end

local function PostBuiltInObservation(v,w,x)
if not IsActiveMappingContext(w,x)then return end
local y=d.session
if not y then return end
u.revision+=1
v.clientId=x
v.providerId="builtin"
v.observationSessionId=y.id
v.observationSessionStartedAt=y.startedAt
v.observationRevision=u.revision
v.beginObservationSession=true
task.defer(function()
if not IsActiveMappingContext(w,x)then return end
pcall(request,{
Url="http://"..f.."/decompiler-observations",
Method="POST",
Headers={
["Content-Type"]="application/json",Accept=
"application/json",
},
Body=e:JSONEncode(v),
})
end)
end

local function ReportBuiltInDecompileSuccess(v,w,x)
if not IsActiveMappingContext(w,x)then return end
local y=os.clock()
if u.lastAt==nil or y-u.lastAt>2 then
u.startedAt=y
u.samples=0
end

u.lastAt=y
u.startedAt=u.startedAt or y
u.samples+=1
if y-u.startedAt<0.25 then return end
if y-u.lastReportAt<0.5 then return end
u.lastReportAt=y

local z=math.max(0.001,y-u.startedAt)
PostBuiltInObservation({
latencyMs=v,
successCount=u.samples,
throughputPerSecond=u.samples/z,
throughputWindowMs=z*1000,
throughputSamples=u.samples,
},w,x)
end

local function ReportBuiltInDecompileFailure(v,w,x,y,z)
if not IsActiveMappingContext(y,z)then return end
t.providerId=nil
t.expiresAt=0
t.blockedBuiltinUntil=os.clock()+5
if x==true then m:Reduce()end
PostBuiltInObservation({
latencyMs=w,
errorMessage=tostring(v or"Built-in decompile failed."),
timedOut=x==true,
},y,z)
end

local function RequestServerDecompile(v,w,x,y)
if type(request)~="function"then
return nil,"request function is unavailable"
end

w=if type(w)=="table"then w else{}
local z={
clientId=y,
bytecode=h(v),
builtinAvailable=type(i)=="function",
}
if type(w.builtinSource)=="string"then
z.builtinSource=w.builtinSource
end
if type(w.builtinLatencyMs)=="number"then
z.builtinLatencyMs=w.builtinLatencyMs
end
if type(w.requestedProvider)=="string"then
z.requestedProvider=w.requestedProvider
end
if type(w.disabledProviders)=="table"then
z.disabledProviders=w.disabledProviders
end

local A,B=RunWithTimeout(r,function()
return request{
Url="http://"..f.."/decompile",
Method="POST",
Headers={
["Content-Type"]="application/json",Accept=
"application/json",
},
Body=e:JSONEncode(z),
}
end)
if not A then
return nil,tostring(B)
end

if type(B)~="table"or type(B.Body)~="string"then
return nil,"Decompile server returned no response body."
end

local C,D=pcall(function()
return e:JSONDecode(B.Body)
end)
if not C or type(D)~="table"then
return nil,"Decompile server returned invalid JSON."
end

local E
if type(D.attemptedProviders)=="table"and type(D.attemptedProviders[1])=="string"then
E=D.attemptedProviders[1]
end

if D.ok==true and type(D.source)=="string"and D.source~=""then
if IsUnusableDecompiledSource(D.source)then
return nil,D.source,false,E
end
return g(D.source),nil,false,E
end
if D.needsBuiltin==true and D.providerId=="builtin"then
return nil,nil,true,E
end

if type(D.error)=="string"and D.error~=""then
return nil,D.error,false,E
end
if type(D.attempts)=="table"then
return nil,table.concat(D.attempts,"\n\n"),false,E
end

return nil,"Decompile server failed without a detailed error.",false,E
end

local function PrepareScriptForMapping(v,w,x,y,z)
x=x or d.generation
y=y or d.clientId
local A=v:GetDebugId()
local B=GetScriptHashForInstance(v)
if w and B then
FetchCachedScriptSources(y,{B})
end

local C=B and d.sourceCacheByHash[B]or nil
if C then
if IsUnusableDecompiledSource(C)then
d.sourceCacheByHash[B]=nil
else
return{
debugId=A,
scriptHash=B,
source=C,
}
end
end

local D=RefreshDecompilerPlan(false,x,y)
local E=z or D
local F=z=="builtin"
if F or ShouldUseDirectBuiltIn(E,x,y)then
return{
debugId=A,
scriptHash=B,
retryProviderId=z,
useDirectBuiltin=true,
forceDirectBuiltinRetry=F,
}
end

local G,H=ReadScriptBytecode(v)
if not G then
return nil,H
end

return{
debugId=A,
scriptHash=B,
bytecode=H,
retryProviderId=z,
}
end

local function BuildServerOptions(v,w)
local x={}
if type(v.retryProviderId)=="string"then
x.requestedProvider=v.retryProviderId
end
if type(w)=="table"then
for y,z in w do
x[y]=z
end
end
return if next(x)==nil then nil else x
end

local function TakeRetryServerOptions(v,w)
local x=BuildServerOptions(v,w)
v.retryProviderId=nil
return x
end

local function DecompileScriptSource(v,w,x,y)
x=x or d.generation
y=y or d.clientId
local z
if not w then
w,z=PrepareScriptForMapping(v,true,x,y)
end
if not w then
return nil,z or"Failed to prepare script for decompile.",nil,nil
end

if type(w.source)=="string"and w.source~=""then
return w.source,nil,w.scriptHash,w
end
if w.useDirectBuiltin==true then
local A=w.forceDirectBuiltinRetry==true or
k.CanAttemptBuiltIn(
w,
t.blockedBuiltinUntil,
os.clock()
)
if A then
w.retryProviderId=nil
w.forceDirectBuiltinRetry=nil
w.initialProviderId=w.initialProviderId or"builtin"
k.MarkBuiltInAttempted(w)
local B,C,D,E=TryBuiltInDecompile(v)
if B then
ReportBuiltInDecompileSuccess(C,x,y)
if w.scriptHash then
RememberScriptSourceForHash(w.scriptHash,B)
end
return B,nil,w.scriptHash,w
end

k.DisableBuiltIn(w)
ReportBuiltInDecompileFailure(D,C,E,x,y)
end
local B,C=l.MaterializeServerFallback(w,function()
return ReadScriptBytecode(v)
end)
if not B then
return nil,C,w.scriptHash,w
end
end

if type(w.bytecode)~="string"then
return nil,"Prepared script is missing bytecode.",w.scriptHash,w
end

local A=TakeRetryServerOptions(
w,
if w.builtinDisabled==true then{disabledProviders={"builtin"}}else nil
)
local B,C,D,E=RequestServerDecompile(
w.bytecode,
A,
x,
y
)
if not w.initialProviderId and type(E)=="string"then
w.initialProviderId=E
end
if D then
local F=k.CanAttemptBuiltIn(
w,
t.blockedBuiltinUntil,
os.clock()
)
if F then
k.MarkBuiltInAttempted(w)
local G,H,I,J=TryBuiltInDecompile(v)
if G then
ReportBuiltInDecompileSuccess(H,x,y)
B,C=RequestServerDecompile(w.bytecode,BuildServerOptions(w,{
requestedProvider="builtin",
builtinSource=G,
builtinLatencyMs=H,
}),x,y)
else
k.DisableBuiltIn(w)
ReportBuiltInDecompileFailure(I,H,J,x,y)
B,C=RequestServerDecompile(w.bytecode,BuildServerOptions(w,{
disabledProviders={"builtin"},
}),x,y)
end
else
k.DisableBuiltIn(w)
B,C=RequestServerDecompile(w.bytecode,BuildServerOptions(w,{
disabledProviders={"builtin"},
}),x,y)
end
end
if not B then
return nil,C,w.scriptHash,w
end

if w.scriptHash then
RememberScriptSourceForHash(w.scriptHash,B)
end
return B,nil,w.scriptHash,w
end

local function ResetDecompilerClient()
t.providerId=nil
t.expiresAt=0
t.refreshToken=nil
t.blockedBuiltinUntil=0
u.startedAt=nil
u.lastAt=nil
u.samples=0
u.lastReportAt=0
u.revision=0
end

return{
DecompileScriptSource=DecompileScriptSource,
FetchCachedScriptSources=FetchCachedScriptSources,
GetScriptHashForInstance=GetScriptHashForInstance,
PrepareScriptForMapping=PrepareScriptForMapping,
RefreshDecompilerPlan=RefreshDecompilerPlan,
ResetDecompilerClient=ResetDecompilerClient,
TakeRetryServerOptions=TakeRetryServerOptions,
}
end end function a.n():typeof(__modImpl())local b=a.cache.n if not b then b={c=__modImpl()}a.cache.n=b end return b.c end end do local function __modImpl()

return function(b)
local c=a.a()
local d=b.ScriptMappingPipeline
local e=b.WorkerPool
local f=b.UploadSession
local g=b.GenerateSessionGuid
local h=b.CoreGui
local i=b.CorePackages
local j=b.ScriptContext
local k=b.getnilinstances
local l=b.WorkerCount
local m=b.Concurrency
local n=b.JobStatus
local o=b.FailedResync
local p=b.UploadClient
local q=b.DecompilerClient
local r=p.EnqueueScriptSourceUpload
local s=p.IsScriptMappingTransportReady
local t=p.ResetScriptSourceUploadQueue
local u=q.DecompileScriptSource
local v=q.FetchCachedScriptSources
local w=q.GetScriptHashForInstance
local x=q.PrepareScriptForMapping
local y=q.RefreshDecompilerPlan
local z=q.ResetDecompilerClient
local A=4
local B=8
local C=256
local D

local function PublishCurrentMappingStatus()
n:Publish()
end

local function RemoveScriptFromMapping(E,F)
local G=d.jobs[E]
if F~=d.generation or not G or G.state=="removed"then return end

d.instances[E]=nil
d:SetJobState(G,"removed")
G.script=nil
G.prepared=nil
r{
kind="remove",
debugId=E,
generation=F,
attempts=0,
}
end

local function AttachScriptToMappingJob(E,F)
E.script=F
d.instances[E.debugId]=F
if E.destroyingConnection then return end
local G=E.generation
E.destroyingConnection=F.Destroying:Once(function()
RemoveScriptFromMapping(E.debugId,G)
end)
end

local function TrackScriptForMapping(E)
return d:TrackJob(E)~=nil
end

local function DeferScriptMappingUntilTransport(E,F,G,H)
local I=H or E:GetDebugId()
local J=d.jobs[I]
if G~=d.generation or not J then return end
if J.state=="mapped"or J.state=="failed"or J.state=="removed"then return end

d:SetJobState(J,"deferred")
AttachScriptToMappingJob(J,E)
J.prepared=F
end

local function RetryScriptMapping(E,F,G,H,I)
local J=I or E:GetDebugId()
local K=d.jobs[J]
if G~=d.generation or not K then return end
if K.state=="mapped"or K.state=="failed"or K.state=="removed"then return end
if string.find(tostring(H),"Timed out",1,true)then
m:Reduce()
end

K.mappingAttempts=(K.mappingAttempts or 0)+1
if K.mappingAttempts>=A then
n:MarkFailed(J,H or"Failed to prepare or decompile script source.")
return
end

d:SetJobState(K,"queued")
AttachScriptToMappingJob(K,E)
K.prepared=F
local L=math.min(2^math.max(0,K.mappingAttempts-1),B)
task.delay(L,function()
if G~=d.generation or K.generation~=G then return end
if K.state~="queued"then return end
if not s(d.clientId)then
DeferScriptMappingUntilTransport(E,F,G,J)
return
end

d.workers:QueueOperation(E,F,G,J)
end)
end

local function QueueMappedScriptSource(E,F,G,H,I)
local J=I or E:GetDebugId()
local K=d.jobs[J]
if not K then
TrackScriptForMapping(J)
K=d.jobs[J]
elseif K.state=="failed"then
TrackScriptForMapping(J)
elseif K.state=="mapped"or K.state=="awaiting_upload"or K.state=="removed"then
return false
end

local L=c.clean(E:GetFullName())
AttachScriptToMappingJob(K,E)

d:SetJobState(K,"awaiting_upload")
r{
kind="source",
debugId=J,
path=L,
source=F,
scriptHash=G,
attempts=0,
generation=H,
}
return true
end

local function MapScriptSource(E,F,G,H)
if G~=d.generation then return end

local I=H or E:GetDebugId()
local J=d.jobs[I]
if not J or J.state~="queued"then return end
if not s(d.clientId)then
DeferScriptMappingUntilTransport(E,F,G,I)
return
end
if not d:TryStartMapping(J)then return end

while d.upload.bytes>=p.UploadQueueMaxBytes do
if G~=d.generation then return end
if not s(d.clientId)then
DeferScriptMappingUntilTransport(E,F,G,I)
return
end
task.wait(0.05)
end

AttachScriptToMappingJob(J,E)
local K=d.clientId
if not F then
local L
F,L=x(
E,
true,
G,
K,
J.initialProviderId
)
if not F then
RetryScriptMapping(E,nil,G,L,I)
return
end
end
J.prepared=F
local L,M,N,O=u(
E,
F,
G,
K
)
J.prepared=O
if not J.initialProviderId and O then
J.initialProviderId=O.initialProviderId
end
if not L then
RetryScriptMapping(E,O,G,M,I)
return
end
if G~=d.generation then return end
if d.jobs[I]~=J then return end
if J.state=="mapped"or J.state=="failed"or J.state=="removed"then return end
J.mappingAttempts=0
m:RecordSuccess()

QueueMappedScriptSource(E,L,N,G,I)
end

D=function(E,F,G,H,I)
if H~=d.generation or type(I)~="string"then return end
RetryScriptMapping(F,G,H,tostring(E),I)
end

d.workers=e.new{
MaxConcurrent=l,
MainCallback=MapScriptSource,
OnError=D,
}

local function GetScriptByDebugId(E)
local F=d.instances[E]
if F then
return F
end

for G,H in game:QueryDescendants"LuaSourceContainer"do
if H.ClassName=="Script"and H.RunContext~=Enum.RunContext.Client then continue end
if H:GetDebugId()~=E then continue end

d.instances[E]=H
return H
end

for G,H in k()do
if not H:IsA"LuaSourceContainer"then continue end

if H.ClassName=="Script"and H.RunContext~=Enum.RunContext.Client then continue end
if H:GetDebugId()~=E then continue end

d.instances[E]=H
return H
end

return nil
end

local function RetryFailedScripts()
if not s(d.clientId)then return end

o:ProcessDue(function(E)
local F=GetScriptByDebugId(E.debugId)
if not F then
o:Defer(E)
return
end
if not o:Claim(E)then return end

AttachScriptToMappingJob(E,F)
d.workers:QueueOperation(
F,
nil,
E.generation,
E.debugId
)
end,function(E,F)
if E.state=="failed"then
o:Defer(E)
else
n:MarkFailed(
E.debugId,
"Failed to run periodic resync: "..tostring(F)
)
end
end)
end

local function StartFailedScriptResync()
o:Start(RetryFailedScripts)
end

local function IsCandidateScriptForMapping(E)
local F=(
E.ClassName=="Script"and(
E.RunContext==Enum.RunContext.Server or
E.RunContext==Enum.RunContext.Legacy
)
)
if F then return false end

local G=(
E.RobloxLocked or
E:IsDescendantOf(h)or
E:IsDescendantOf(i)or
E:IsDescendantOf(j)
)
if G then return false end

local H=E:GetDebugId()
if d.jobs[H]then return false end

return true
end

local function QueueScriptForMapping(E,F)
local G=E:GetDebugId()
if not TrackScriptForMapping(G)then return end
AttachScriptToMappingJob(d.jobs[G],E)

n:Publish()
local H=d.generation
if s(d.clientId)then
d.workers:QueueOperation(E,F,H,G)
else
DeferScriptMappingUntilTransport(E,F,H,G)
end
end

local function ResumeDeferredScriptMappings()
if not s(d.clientId)then return end

for E,F in d.jobs do
if F.generation==d.generation and F.state=="deferred"then
d:SetJobState(F,"queued")
d.workers:QueueOperation(F.script,F.prepared,F.generation,E)
end
end
end

local function StartScriptMapping(E)
if not s(E)then return end

d.clientId=E
y(true,d.generation,E)

if not d.descendantConnection then
d.descendantConnection=game.DescendantAdded:Connect(function(F)
if not F:IsA"LuaSourceContainer"then
return
end

if not IsCandidateScriptForMapping(F)then return end
QueueScriptForMapping(F)
end)
end

if d.initialScanRunning or d.initialScanFinished then return end
d.initialScanRunning=true
local F=d.generation


task.spawn(function()
local G={}
local H=false local
I=pcall(function()
local I={
game:QueryDescendants"LuaSourceContainer",
k()
}
local J={}

for K,L in I do
for M,N in L do
if F~=d.generation then return end
local O,P=pcall(function()
if not N:IsA"LuaSourceContainer"then return nil end
if not IsCandidateScriptForMapping(N)then return nil end
return N:GetDebugId()
end)
if not O then
continue
end
if not P then continue end
if J[P]then continue end
J[P]=true
if not TrackScriptForMapping(P)then continue end
AttachScriptToMappingJob(d.jobs[P],N)
table.insert(G,{script=N,debugId=P})
end
end

n:Publish()

local K={}
local L={}
local function flushPreparedScripts()
v(E,K)
for M,N in L do
if F~=d.generation then return end
if s(E)then
d.workers:QueueOperation(N.script,nil,F,N.debugId)
else
DeferScriptMappingUntilTransport(N.script,nil,F,N.debugId)
end
end
table.clear(K)
table.clear(L)
end

for M,N in G do
if F~=d.generation then return end
local O=w(N.script)
if O then table.insert(K,O)end
table.insert(L,N)

if#L>=C then
flushPreparedScripts()
end
if M%250==0 then task.wait()end
end
flushPreparedScripts()

H=true
end)

if F~=d.generation then return end
d.initialScanRunning=false
if I and H then
d.initialScanFinished=true
d.stateVersion+=1
PublishCurrentMappingStatus()
return
end

for J,K in G do
local L=d.jobs[K.debugId]
if d:CanDeferScanJob(L,F)then
local M,N=pcall(
DeferScriptMappingUntilTransport,
K.script,
L.prepared,
F,
K.debugId
)
if not M then
local O,P=pcall(
RetryScriptMapping,
K.script,
L.prepared,
F,
tostring(N),
K.debugId
)
if not O then
n:MarkFailed(
K.debugId,
"Scan recovery failed: "..tostring(P),
false
)
end
end
end
end
task.delay(1,function()
ResumeDeferredScriptMappings()
StartScriptMapping(E)
end)
end)
end

local function ResetScriptMappingState(E)
for F,G in d.jobs do
if G.destroyingConnection then G.destroyingConnection:Disconnect()end
end
local F=d.descendantConnection
local G=d.generation+1
local H=f.new(
g(),
DateTime.now().UnixTimestampMillis,
G
)
d:Reset(E,H)
z()

if F then
F:Disconnect()
d.descendantConnection=nil
end

if d.workers then
d.workers:SetMaxConcurrent(d.currentWorkers)
d.workers:Reset()
end

t()
end

return{
DecompileScriptSource=u,
GetScriptByDebugId=GetScriptByDebugId,
QueueMappedScriptSource=QueueMappedScriptSource,
ResetScriptMappingState=ResetScriptMappingState,
ResumeDeferredScriptMappings=ResumeDeferredScriptMappings,
StartFailedScriptResync=StartFailedScriptResync,
StartScriptMapping=StartScriptMapping,
}
end end function a.o():typeof(__modImpl())local b=a.cache.o if not b then b={c=__modImpl()}a.cache.o=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=b.Console
local e=b.Encode
local f=b.LogService


local g={260,261,262,266,274,277,278,279,288,289,290,296,297,298,302,1024,1025,1026,1027,1028,1029,1030}

local function Compile(h,i)
local j,k=loadstring(h,"="..i)
if not j then error(k,0)end
return j
end

c:BindToType("execute",function(h)
local i=string.match(tostring(h.label or"mcp"),"([^/\\]+)$")or"mcp"
local j=Compile(h.source,i)
local k=d.count
local l,m="running"
task.defer(function()
setthreadidentity(h.threadContext or 8)
local n,o=xpcall(j,function(n)

return(string.gsub(debug.traceback(tostring(n),2),"\n[^\n]*\n*$",""))
end)
l=if n then"finished"else"failed"
if not n then
m=o

task.spawn(error,o,0)
end
end)

local n=os.clock()+math.clamp(tonumber(h.waitSeconds)or 2,0,60)
while l=="running"and os.clock()<n do
task.wait()
end
return l,{error=m,printed=d:Since(k)}
end)

c:BindToType("rejoin",function()
local h=b.GuiService:GetErrorCode()
if h.Value==0 then error("The game is still connected.",0)end
local i='"'..b.GuiService:GetErrorMessage()..'" ('..h.Name..")"
if not table.find(g,h.Value)then
error("Roblox shows "..i..". That is no lost connection, so tell the user instead of joining again.",0)
end
b.TeleportService:Teleport(game.PlaceId,b.Players.LocalPlayer)
return i
end)

c:BindToType("start-script-mapping",function()
return b.RequestScriptMapping()
end)

c:BindToType("get-console-output",function(h)
return d:Report(f:GetLogHistory(),{
limit=math.clamp(tonumber(h.limit)or 20,1,200),
level=h.level,
filter=h.filter,
sinceSeconds=h.sinceSeconds,
oldestFirst=h.logsOrder=="OldestFirst",
summaryOnly=h.summaryOnly==true,
})
end)

c:BindToType("get-data-by-code",function(h)
local i=Compile(h.source,"mcp")
local j=d.count
setthreadidentity(h.threadContext or 8)
local k=table.pack(i())
setthreadidentity(8)
return e.values(k,h.maxStringChars),{printed=d:Since(j)}
end)
end end function a.p():typeof(__modImpl())local b=a.cache.p if not b then b={c=__modImpl()}a.cache.p=b end return b.c end end do local function __modImpl()


return function(b,c)
if not b then error(c,0)end
return b
end end function a.q():typeof(__modImpl())local b=a.cache.q if not b then b={c=__modImpl()}a.cache.q=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=a.q()
local e=b.ScriptMappingPipeline
local f=b.GetScriptByDebugId
local g=b.DecompileScriptSource
local h=b.QueueMappedScriptSource
local i=b.Resolve


c:BindToType("get-script-content",function(j)
local k
if j.debugId then

k=f(j.debugId)
d(k,"No live script instance found for ScriptProxy with DebugId: "..tostring(j.debugId))
else
setthreadidentity(8)
k=if j.path then i(j.path)else d(loadstring(j.source,"=mcp"))()
d(typeof(k)=="Instance","Script instance is not an instance.")
d(k:IsA"LuaSourceContainer",k:GetFullName().." is a "..k.ClassName..", not a script.")
d(not(
k.ClassName=="Script"and
k.RunContext~=Enum.RunContext.Client
),"Script instance is a server-only Script.")
end

local l,m,n=g(
k,
nil,
e.generation,
e.clientId
)
d(l,"Failed to decompile script: "..tostring(m))

local o=k:GetDebugId()
local p=e.jobs[o]
if e.clientId and(not p or p.state~="mapped")then
h(
k,
l,
n,
e.generation,
o
)
end
return l
end)
end end function a.r():typeof(__modImpl())local b=a.cache.r if not b then b={c=__modImpl()}a.cache.r=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=b.MarketplaceService
local e=b.RobloxReplicatedStorage
local f=b.Encode
local g=b.Resolve
local h=300

local function Detail(i)
local j
if i:IsA"ValueBase"then
j="Value"
elseif i:IsA"TextLabel"or i:IsA"TextButton"or i:IsA"TextBox"then
j="Text"
else
return""
end
return" "..j.." = "..f.value(i[j],80)
end

local function Title(i)
local j=#i:GetChildren()
return i.Name.." ["..i.ClassName.."]"..(if j>0 then" "..j else"")
end

c:BindToType("search-instances",function(i)
local j=g(i.root):QueryDescendants(i.selector)
if#j==0 then return"0 found."end

local k=math.clamp(tonumber(i.limit)or 20,1,100)
local l={#j.." found"..(if#j>k then", the first "..k..":"else":")}
for m=1,math.min(k,#j)do
local n=j[m]
local o,p=pcall(Detail,n)
table.insert(l,n:GetFullName().." ["..n.ClassName.."]"..(if o then p else""))
end
return table.concat(l,"\n")
end)

c:BindToType("get-game-info",function(i)
local j={PlaceId=game.PlaceId,GameId=game.GameId,PlaceVersion=game.PlaceVersion,JobId=game.JobId}
local k,l=pcall(d.GetProductInfo,d,game.PlaceId)
if k then
j.PlaceName=l.Name
j.Creator=l.Creator.Name
j.CreatorType=l.Creator.CreatorType
j.CreatorId=l.Creator.CreatorTargetId
j.PlaceDescription=if i.includeDescription==true then l.Description else nil
else
j.PlaceName="unknown: "..tostring(l)
end
local m,n=pcall(function()return e.GetServerType:InvokeServer()end)
j.ServerType=if m then n else"unknown: "..tostring(n)
return f.value(j,5000)
end)

c:BindToType("get-descendants-tree",function(i)
local j=g(i.root)
local k=math.clamp(tonumber(i.maxDepth)or 2,0,5)
local l=math.clamp(tonumber(i.maxChildren)or 20,1,30)
local m=if i.classFilter~=""then i.classFilter else nil
local n={Title(j)}

if i.summaryOnly==true then
local o,p,q=0,{},{}
local function count(r,s)
if s>k then return end
for t,u in r:GetChildren()do
if not m or u:IsA(m)then
o+=1
if not p[u.ClassName]then table.insert(q,u.ClassName)end
p[u.ClassName]=(p[u.ClassName]or 0)+1
end
count(u,s+1)
end
end
count(j,1)
table.sort(q,function(r,s)
if p[r]~=p[s]then return p[r]>p[s]end
return r<s
end)
for r,s in q do q[r]=s.." "..p[s]end
local r=if m then" "..m else""
table.insert(n,o..r.." below it down to depth "..k..": "..table.concat(q,", "))
return table.concat(n,"\n")
end

local o=h
local function draw(p,q)
local r=string.rep("  ",q)
local s,t=p:GetChildren(),0
for u,v in s do
if t>=l or o<=0 then
table.insert(n,r.."... "..#s-u+1 .." more")
return
end
local w=not m or v:IsA(m)
if not w and q>=k then continue end

table.insert(n,r..Title(v))
local x=#n
if q<k then draw(v,q+1)end

if not w and#n==x then
table.remove(n)
continue
end
t+=1
o-=1
end
end
if k>0 then draw(j,1)end
return table.concat(n,"\n")
end)
end end function a.s():typeof(__modImpl())local b=a.cache.s if not b then b={c=__modImpl()}a.cache.s=b end return b.c end end do local function __modImpl()

local b=a.q()
local c="https://gitlab.com/upio/cobalt/-/releases/permalink/latest/downloads/Cobalt.luau"


return function()
if getgenv().Cobalt then return getgenv().Cobalt end

local d,e=pcall(function()loadstring(game:HttpGet(c))()end)
b(d,"Failed to load Cobalt: "..tostring(e))
local f=os.clock()+10
while not getgenv().Cobalt and os.clock()<f do task.wait(0.1)end
return b(getgenv().Cobalt,"Cobalt loaded but failed to initialize within 10 seconds.")
end end function a.t():typeof(__modImpl())local b=a.cache.t if not b then b={c=__modImpl()}a.cache.t=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=a.q()
local e=b.Encode
local f=a.t()


local function DescribeCall(g,h)
local i="  "..g.."."
if typeof(h.Origin)=="Instance"then
i..=" from "..h.Origin:GetFullName()..(if h.Line then":"..h.Line else"")
elseif h.IsExecutor then
i..=" from the executor"
end
i..=": "..(if h.Arguments.n==0 then"no arguments"else e.values(h.Arguments))
if h.InvokeResult then i..=" returned "..e.values(h.InvokeResult)end
return(string.gsub(i,"\n","\n    "))
end

local function List(g,h)
local i=string.lower(h.nameFilter or"")
local j=math.clamp(tonumber(h.limit)or 10,1,100)
local k=if h.summaryOnly==true then 0 else math.clamp(tonumber(h.maxCallsPerRemote)or 2,0,20)

local l={}
for m,n in if h.direction=="Outgoing"or h.direction=="Incoming"then{h.direction}else{"Outgoing","Incoming"}do
for o,p in g.Logs[n]do
if typeof(p.Instance)~="Instance"then continue end
if not string.find(string.lower(p.Instance.Name),i,1,true)then continue end
table.insert(l,{side=n,log=p,calls=#p.Calls})
end
end
if#l==0 then return"0 found."end
table.sort(l,function(m,n)return m.calls>n.calls end)

local m={#l.." found"..(if#l>j then", the "..j.." with most calls:"else":")}
for n=1,math.min(j,#l)do
local o,p,q=l[n].side,l[n].log,l[n].calls
local r=p.Instance.ClassName
local s=p.Method or((g.FunctionForClasses or{})[o]or{})[r]or""
table.insert(m,o.." "..p.Instance:GetFullName().." ["..r.."] "..s.." x"..q
..(if p.Blocked then", blocked"else"")..(if p.Ignored then", ignored"else""))
for t=math.max(1,q-k+1),q do
table.insert(m,DescribeCall(t,p.Calls[t]))
end
end
return table.concat(m,"\n")
end


local function Switch(g,h,i,j,k)
local l={}
for m,n in g.Logs[h.direction]do
if typeof(n.Instance)~="Instance"then continue end
local o=n.Instance:GetFullName()
if n.Instance.Name~=h.remoteName and o~=h.remoteName then continue end
if(n[i]==true)~=k then n[j](n)end
table.insert(l,o)
end
d(#l>0,"No remote '"..h.remoteName.."' in the "..h.direction.." logs. It has to be logged at least once.")
return i.." = "..tostring(k).." for "..table.concat(l,", ")
end

c:BindToType("remote-spy",function(g)
local h=f().shared
local i=g.operation
if i=="list"then return List(h,g)end
if i=="block"or i=="unblock"then return Switch(h,g,"Blocked","Block",i=="block")end
if i=="ignore"or i=="unignore"then return Switch(h,g,"Ignored","Ignore",i=="ignore")end
if i=="clear"then
h.ClearLogs()
return"All remote spy logs are cleared."
end

local j={Outgoing=0,Incoming=0}
for k in j do
for l in h.Logs[k]do j[k]+=1 end
end
return"Cobalt is loaded. Outgoing remotes: "..j.Outgoing..", incoming remotes: "..j.Incoming.."."
end)
end end function a.u():typeof(__modImpl())local b=a.cache.u if not b then b={c=__modImpl()}a.cache.u=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=a.q()
local e=b.VirtualInputManager
local f=b.Encode
local g=b.Resolve
local h={"MouseButton1Down","MouseButton1Up","MouseButton1Click","Activated"}
local i={"MouseButton2Down","MouseButton2Up","MouseButton2Click",table.unpack(h)}

c:BindToType("type-text-box",function(j)
local k=g(j.path)
d(k:IsA"TextBox",k:GetFullName().." is a "..k.ClassName..", not a TextBox.")

k:CaptureFocus()
task.wait(0.05)
if j.useKeyPress then
for l,m in utf8.codes(j.text)do
e:SendTextInputCharacterEvent(utf8.char(m),nil)
task.wait()
end
task.wait(0.05)
else
k.Text=j.text
end
k:ReleaseFocus(j.enter==true)
return"Typed into "..k:GetFullName()..". Its text is now "..f.value(k.Text).."."
end)

c:BindToType("click-button",function(j)
local k=g(j.path)
d(k:IsA"GuiButton",k:GetFullName().." is a "..k.ClassName..", not a GuiButton.")
d(typeof(firesignal)=="function","Your executor does not support 'firesignal', which is required for this command.")

local l=h
if j.action then
d(table.find(i,j.action),"Invalid action. Valid actions are: "..table.concat(i,", "))
l={j.action}
end

local m,n={},0
for o,p in l do
local q=if type(getconnections)=="function"then#getconnections(k[p])else"?"
n+=if q=="?"then 1 else q
m[o]=p.." "..q
end
for o,p in l do firesignal(k[p])end
return"Clicked "..k:GetFullName()..". Listeners: "..table.concat(m,", ").."."
..(if n==0 then" No script listens, so nothing happened."else"")
end)
end end function a.v():typeof(__modImpl())local b=a.cache.v if not b then b={c=__modImpl()}a.cache.v=b end return b.c end end do local function __modImpl()


return function(b,c)
local d=a.q()
local e=b.VirtualInputManager
local f=b.Encode
local g=b.Resolve
local h=b.Players.LocalPlayer
local i=10

local j=4
local k

local function Numbers(l,m)
local n={}
for o in string.gmatch(l,"[^,]+")do
local p=tonumber(o)
if not p then return nil end
table.insert(n,p)
end
return if#n==m then n else nil
end

local function Describe(l)
return l:GetFullName().." ["..l.ClassName.."]"
end


local function Locate(l)
local m=Numbers(l,3)
if m then return Vector3.new(m[1],m[2],m[3])end
local n=g(l)
if n:IsA"BasePart"then return n.Position,n end
if n:IsA"Attachment"then return n.WorldPosition,n end
d(n:IsA"PVInstance",Describe(n).." has no place in the world.")
return n:GetPivot().Position,n
end


local function Aim(l)
local m=Numbers(l,2)
if m then return m[1],m[2],l,""end

local n=g(l)
local o=n:IsA"GuiObject"
local p=b.GuiService:GetGuiInset().Y
local q,r
if o then
local s,t=n.AbsolutePosition,n.AbsoluteSize
q,r=s.X+t.X/2,s.Y+t.Y/2+p
else
local s,t=workspace.CurrentCamera:WorldToViewportPoint((Locate(l)))
d(t,n:GetFullName().." is not in view. Turn the camera to it first.")
q,r=s.X,s.Y
end


local s,t
for u,v in h.PlayerGui:GetGuiObjectsAtPosition(q,r-p)do
t=v==n
if t then break end
if v.Active and not s and not v:IsDescendantOf(n)then s=v end
end
d(t or not o,n:GetFullName().." is not on the screen: it is hidden, or outside.")
local u=if s then" "..Describe(s).." lies over it and may catch it."else""
return q,r,n:GetFullName().." ("..math.round(q)..", "..math.round(r)..")",u
end

c:BindToType("mouse",function(l)
local m=l.action
d(m~="drag"or l.to,"A drag needs to.")
local n,o,p,q=Aim(l.at)
local r,s,t
if m=="drag"then r,s,t=Aim(l.to)end
local u=if l.right then 1 else 0
local function set(v,w,x)
e:SendMouseButtonEvent(w,x,u,v,nil,0)
end

e:SendMouseMoveEvent(n,o,nil)

if m~="move"then task.wait(0.05)end
if m=="click"then
set(true,n,o)
task.wait(l.holdSeconds)
set(false,n,o)
elseif m=="down"or m=="up"then
set(m=="down",n,o)
elseif m=="scroll"then
for v=1,math.abs(l.amount)do
e:SendMouseWheelEvent(n,o,l.amount>0,nil)
task.wait()
end
elseif m=="drag"then
set(true,n,o)
local v,w=pcall(function()
for v=1,i do
task.wait(math.max(l.holdSeconds,0.3)/i)
local w=v/i
e:SendMouseMoveEvent(n+(r-n)*w,o+(s-o)*w,nil)
end
task.wait(0.05)
end)
set(false,r,s)
if not v then error(w,0)end
return"drag from "..p.." to "..t.."."..q
end
return m.." at "..p.."."..q
end)

c:BindToType("keyboard",function(l)
local m={}

for n,o in l.keys do
m[n]=Enum.KeyCode:FromName(o)
d(m[n],"There is no key "..o..". Use names of Enum.KeyCode, such as E, Space or LeftShift.")
end
if l.action~="up"then
for n,o in m do e:SendKeyEvent(true,o,false,nil)end
end
if l.action=="press"then task.wait(l.holdSeconds)end
if l.action~="down"then
for n=#m,1,-1 do e:SendKeyEvent(false,m[n],false,nil)end
end
return l.action..": "..table.concat(l.keys," + ").."."
end)

local function FlatDistance(l,m)
return math.sqrt((l.X-m.X)^2+(l.Z-m.Z)^2)
end

local function Walk(l,m,n,o)
local p=b.PathfindingService:CreatePath()
pcall(function()p:ComputeAsync(l:GetPivot().Position,n)end)
local q={{Position=n}}
if p.Status==Enum.PathStatus.Success then q=p:GetWaypoints()end
for r,s in q do
if s.Action==Enum.PathWaypointAction.Jump then m.Jump=true end
m:MoveTo(s.Position)
local t,u=l:GetPivot().Position,os.clock()
while FlatDistance(l:GetPivot().Position,s.Position)>j do
if m.Health<=0 or h.Character~=l then return"The character died or was replaced."end
if os.clock()>o then return"Out of time."end
task.wait(0.1)
local v=l:GetPivot().Position
if(v-t).Magnitude>1 then t,u=v,os.clock()end
if os.clock()-u>2 then return"Stuck: something is in the way."end

m:MoveTo(s.Position)
end
end
return"Arrived."
end

c:BindToType("move-character",function(l)
local m=h.Character
local n=m and m:FindFirstChildOfClass"Humanoid"
d(n,"There is no character now.")
local o,p=Locate(l.to)
local q
if l.how=="walk"then
q=Walk(m,n,o,os.clock()+l.timeoutSeconds)
if q~="Arrived."then n:MoveTo(m:GetPivot().Position)end
else
if p then
local r=if p:IsA"BasePart"then p.Size elseif p:IsA"Model"then p:GetExtentsSize()else nil
o+=Vector3.new(0,(if r then r.Y/2 else 0)+3,0)
end
if n.Sit then

n.Sit=false
task.wait(0.2)
end
m:PivotTo(CFrame.new(o))

task.wait(1)
q="Teleported."
end
local r=m:GetPivot().Position
local s={math.round(r.X),math.round(r.Y),math.round(r.Z)}
return q.." The character is at "..table.concat(s,", ")..", "..math.round((r-o).Magnitude).." studs from there."
end)

c:BindToType("interact",function(l)
local m=g(l.path)
local n
for o,p in{"ProximityPrompt","ClickDetector","TouchTransmitter"}do
n=if m:IsA(p)then m else m:FindFirstChildWhichIsA(p,true)
if n then break end
end
d(n,m:GetFullName().." holds no ProximityPrompt, ClickDetector or touch part.")
if n:IsA"ProximityPrompt"then
fireproximityprompt(n)
elseif n:IsA"ClickDetector"then
fireclickdetector(n)
else
local o=h.Character
local p=o and o:FindFirstChild"HumanoidRootPart"
d(p,"There is no character now.")
firetouchinterest(p,n.Parent,0)
task.wait()
firetouchinterest(p,n.Parent,1)
end
return"Used "..Describe(n).."."
end)

c:BindToType("camera",function(l)
local m=workspace.CurrentCamera
if not l.at then
m.CameraType,k=k or Enum.CameraType.Custom,nil
return"The camera is back with the game."
end
local n=Locate(l.at)
local o=if l.from then Locate(l.from)else n+Vector3.new(0.6,0.5,0.6)*l.distance
k=k or m.CameraType
m.CameraType=Enum.CameraType.Scriptable
m.CFrame=CFrame.lookAt(o,n)

task.wait()
task.wait()
local p=(m.CFrame.Position-o).Magnitude<1
return"The camera looks at "..f.value(n).." from "..f.value(o).."."
..(if p then""else" The game moves the camera itself and took it back.")
end)

c:BindToType("inspect-instance",function(l)
local m=g(l.path)
local n=l.filter and string.lower(l.filter)
local function wanted(o)
return not n or string.find(string.lower(o),n,1,true)~=nil
end
local o,p=pcall(Instance.new,m.ClassName)
local q={}
for r,s in b.ReflectionService:GetPropertiesOfClass(m.ClassName)do
local t=s.Name
if t=="Name"or t=="Parent"or t=="ClassName"or not wanted(t)then continue end
local u,v=pcall(function()return m[t]end)
if not u or v==nil then continue end
if o and not l.all and not n then
local w,x=pcall(function()return p[t]end)
if w and x==v then continue end
end
table.insert(q,t.." = "..f.value(v,200))
end
if o then p:Destroy()end
table.sort(q)
table.insert(q,1,Describe(m))

local r={}
for s,t in m:GetAttributes()do
if wanted(s)then table.insert(r,s.." = "..f.value(t,200))end
end
table.sort(r)
if#r>0 then
table.insert(q,"Attributes:")
table.move(r,1,#r,#q+1,q)
end
if n and#q==1 then table.insert(q,"No property or attribute has '"..l.filter.."' in its name.")end
local s=m:GetTags()
if#s>0 and not n then table.insert(q,"Tags: "..table.concat(s,", "))end
return table.concat(q,"\n")
end)
end end function a.w():typeof(__modImpl())local b=a.cache.w if not b then b={c=__modImpl()}a.cache.w=b end return b.c end end do local function __modImpl()


local b=a.a()

local c=2000
local d=5
local e=5
local f=300

local function shorten(g)
local h,i=b.cut((string.gsub(g,"%s*\n%s*"," ")),f)
return h..i
end

local function sign(g)return if g>0 then 1 elseif g<0 then-1 else 0 end


return function(g)
local h={started=g(),entries={},count=0,events=0,recent={},values={},changes={}}

local function push(i,j)
local k=g()-h.started
local l={subject=i,text=j,first=k,last=k,count=1}
h.count+=1
h.entries[h.count]=l
h.entries[h.count-c]=nil
return l
end


function h.Add(i,j,k)
k=shorten(k)
local l=g()-i.started
local m={}
for n,o in i.recent[j]or{}do
if l-o.last<=d then table.insert(m,o)end
end
i.recent[j]=m

local n
for o,p in m do
if p.text==k then n=p end
end
if not n and#m>=e then
n=m[#m]
n.varied=true
end
if n then
n.count+=1
n.last=l
return
end
i.events+=1
table.insert(m,push(j,k))
end

local function change(i,j,k,l)
local m=typeof(j)
local n=if m=="number"and k and typeof(k.value)=="number"then sign(j-k.value)
elseif m=="Vector3"then"moves"
else nil
local o=h.changes[i]
local p=g()-h.started

if n and o and o.direction==n and o.events==h.events and p-o.last<=d then
o.to=l
o.count+=1
o.last=p
return
end
o=push(i,nil)
o.from,o.to=if k then k.text else"nil",l
o.direction,o.events=n,h.events
h.changes[i]=o
end


function h.Sample(i,j)
local k={}
for l in j do table.insert(k,l)end
for l in i.values do
if j[l]==nil then table.insert(k,l)end
end
table.sort(k,function(l,m)return tostring(l)<tostring(m)end)
for l,m in k do
local n,o=j[m],i.values[m]
if typeof(n)=="Vector3"then n=Vector3.new(math.round(n.X),math.round(n.Y),math.round(n.Z))end
local p=b.value(n)
if i.sampled and p~=(if o then o.text else"nil")then change(tostring(m),n,o,p)end
i.values[m]=if n~=nil then{value=n,text=p}else nil
end
i.sampled=true
end

local function describe(i)
local j=string.format("%.1f",i.first)
local k=string.format("%.1f",i.last)
if k~=j then j..="-"..k end
local l=j.."s "..i.subject..": "
if i.to then
return l..shorten(i.from).." -> "..shorten(i.to)..(if i.count>1 then" ("..i.count.." changes)"else"")
end
if i.count==1 then return l..i.text end
return l..i.text.." (x"..i.count..(if i.varied then", with other values)"else")")
end


function h.Read(i,j)
local k=string.lower(j.filter or"")
local l={}
for m=math.max(0,i.count-c)+1,i.count do
local n=i.entries[m]
if n.last<(j.fromSeconds or 0)or n.first>(j.toSeconds or math.huge)then continue end
local o=describe(n)
if string.find(string.lower(o),k,1,true)then
table.insert(l,{index=m,last=n.last,line=o})
end
end

local m=j.limit or 100
local n=#l
if n>m then
table.sort(l,function(o,p)
if o.last~=p.last then return o.last>p.last end
return o.index>p.index
end)
for o=n,m+1,-1 do l[o]=nil end
table.sort(l,function(o,p)return o.index<p.index end)
end

local o={}
for p,q in i.values do table.insert(o,tostring(p).." = "..shorten(q.text))end
table.sort(o)
local p=math.floor((i.stopped or g())-i.started)
local q=i.count.." events"
if i.count>c then q..=", "..i.count-c.." oldest dropped"end
if n<math.min(i.count,c)then q..=", "..n.." match"end
if n>m then q..=", the newest "..m.." of them"end
local r={
(if i.stopped then"Stopped after "else"Recording for ")..p.." s: "..q..".",
"Now: "..(if#o>0 then table.concat(o,", ")else"nothing is sampled"),
}
for s,t in l do table.insert(r,t.line)end
return table.concat(r,"\n")
end

return h
end end function a.x():typeof(__modImpl())local b=a.cache.x if not b then b={c=__modImpl()}a.cache.x=b end return b.c end end do local function __modImpl()

local b=a.a()
local c=a.t()
local d=a.x()
local e=a.q()
local f=3600
local g=5

return function(h,i)

local function Sampler(j,k)
local l,m=loadstring(j,"=mcp")
if not l then error(m,0)end
local function Run()
setthreadidentity(k)
local n=table.pack(pcall(l))
setthreadidentity(8)
if not n[1]then error(n[2],0)end
return n[2]
end
local n=Run()
if type(n)=="function"then
l=n
n=Run()
end
e(type(n)=="table","The code has to return a table of named values, or a function that returns one.")
return Run,n
end


local function RemoteReader(j)
local k=c().shared.Logs
local l={}
local function Each(m)
for n,o in{Outgoing="-> ",Incoming="<- "}do
for p,q in k[n]do
local r,s=l[q]or 0,#q.Calls
l[q]=s
if not m or r==s or typeof(q.Instance)~="Instance"then continue end
local t=q.Instance:GetFullName()
if not string.find(string.lower(t),string.lower(j),1,true)then continue end
for u=if r>s then 1 else r+1,s do
local v=q.Calls[u]
m(o..t,(if v.Arguments.n==0 then"no arguments"else b.values(v.Arguments))
..(if v.IsExecutor then" (by the executor)"else""))
end
end
end
end
Each()
return Each
end

local function Start(j)
local k,l
if j.source then k,l=Sampler(j.source,j.threadContext or 8)end
local m=if j.remotes then RemoteReader(j.remotes)else nil
if getgenv().MCP_Recording then getgenv().MCP_Recording.Stop()end

local n=d(os.clock)
local o,p={},{}
local q,r,s=h.Console.count,"",true
if l then n:Sample(l)end

table.insert(o,h.LogService.MessageOut:Connect(function(t,u)
if u.Name=="MessageError"then n:Add("error",(string.gsub(t,"%s*Stack Begin%s*Stack End%s*$","")))end
end))
local t=h.Players.LocalPlayer:FindFirstChildOfClass"PlayerGui"
for u,v in{t,if gethui then gethui()else nil}do
table.insert(o,v.DescendantAdded:Connect(function(w)
if w:IsA"TextLabel"then p[w]=0 end
end))
end

local function Tick()
local u=h.Console.lines
for v=q+1,h.Console.count do
local w=u[v]
if w then n:Add(if w.level=="Warning"then"warn"else"print",w.text)end
end
q=h.Console.count
if m then m(function(v,w)n:Add(v,w)end)end

for v,w in p do
p[v]=nil
if v.Text~=""then
local x=v:FindFirstAncestorWhichIsA"LayerCollector"
local y=if x then x.Name else""

if y~="Cobalt"then n:Add(if x then"text "..y else"text",v.Text)end
end
if v.Text==""and w<g then p[v]=w+1 end
end
local v,w=pcall(h.GuiService.GetErrorMessage,h.GuiService)
if v and w~=r then
r=w
if w~=""then n:Add("Roblox shows",w)end
end
if k then
local x,y=pcall(k)
if not x then
n:Add("code",tostring(y))
elseif type(y)=="table"then
n:Sample(y)
end
end
end

local function Stop()
if not s then return end
s=false
n.stopped=os.clock()
for u,v in o do v:Disconnect()end
end

getgenv().MCP_Recording={Stop=Stop,Read=function(u)return n:Read(u)end}
task.spawn(function()
while true do
task.wait(j.intervalSeconds or 0.2)
if not s then return end
if os.clock()-n.started>f then return Stop()end
local u,v=pcall(Tick)
if not u then n:Add("recorder",tostring(v))end
end
end)
end

i:BindToType("record",function(j)
if j.operation=="start"then Start(j)end
local k=e(getgenv().MCP_Recording,"Nothing is recorded in this place. A place change ends a recording, so start it again.")
if j.operation=="stop"then k.Stop()end
return k.Read(j)
end)
end end function a.y():typeof(__modImpl())local b=a.cache.y if not b then b={c=__modImpl()}a.cache.y=b end return b.c end end do local function __modImpl()

return function(b)
local c=b.CreateBridge
local d=b.ScriptMappingPipeline
local e=b.StartUploadQueue
local f=b.PublishScriptMappingStatus
local g=b.ResetScriptMappingState
local h=b.StartScriptMapping
local i=b.StartFailedScriptResync
local j=b.ResumeDeferredScriptMappings
local k=b.RecordBridgeEnded
local l={a.p()
,a.r()
,a.s()
,a.u()
,a.v()
,a.w()
,a.y()
,
}
local m=1

local n=getgenv().DisableInitialScriptDecompMapping==false

local function StartMapping(o)
h(o)
i()
j()
f()
end

b.RequestScriptMapping=function()
if n then return"running"end
n=true
d.disabled=false
d.stateVersion+=1
StartMapping(d.clientId)
return"started"
end


local o={}
getgenv().MCP_Connector=o
local function IsCurrent()
return getgenv().MCP_Connector==o
end

local function BindHandlers(p)
for q,r in l do
r(b,p)
end
end


while IsCurrent()do
local p,q=pcall(c,BindHandlers)

if not p then
task.wait(m)
m=math.min(m*2,4)
continue
end
m=1

local r=q.ClientId
d.bridge=q
e()

if d.clientId~=r then
g(r)
end

if n then
StartMapping(r)
else
d.clientId=r
d.disabled=true
d.stateVersion+=1
f()
end

while q.Connected and IsCurrent()do
task.wait(0.1)
end
k(q)
q:Close()
d.bridge=nil
task.wait(1)
end

d.stopped=true
g(nil)
end end function a.z():typeof(__modImpl())local b=a.cache.z if not b then b={c=__modImpl()}a.cache.z=b end return b.c end end end




if getgenv().MCP_Loaded==true then
return
end

getgenv().MCP_Loaded=true

local b=getgenv().BridgeURL or getgenv().bridgeurl or...or"localhost:16384"
getgenv().BridgeURL=b
getgenv().bridgeurl=b


while not game:IsLoaded()and game:GetService"GuiService":GetErrorCode().Value==0 do task.wait(0.1)end


local c=cloneref or function(c)return c end

local d:RobloxReplicatedStorage=c(game:GetService"RobloxReplicatedStorage")
local e:VirtualInputManager=c(Instance.new"VirtualInputManager")
local f:MarketplaceService=c(game:GetService"MarketplaceService")
local g:CoreGui=c(game:GetService"CoreGui")
local h:CorePackages=c(game:GetService"CorePackages")
local i:ScriptContext=c(game:GetService"ScriptContext")
local j:HttpService=c(game:GetService"HttpService")
local k:LogService=c(game:GetService"LogService")
local l:GuiService=c(game:GetService"GuiService")
local m:Players=c(game:GetService"Players")
local n:TeleportService=c(game:GetService"TeleportService")
local o:PathfindingService=c(game:GetService"PathfindingService")
local p=c(game:GetService"ReflectionService")



local q
do




local r='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'


q=base64encode or function(s)
return((s:gsub('.',function(t)
local u,v='',t:byte()
for w=8,1,-1 do u=u..(v%2^w-v%2^(w-1)>0 and'1'or'0')end
return u
end)..'0000'):gsub('%d%d%d?%d?%d?%d?',function(t)
if(#t<6)then return''end
local u=0
for v=1,6 do u=u+(t:sub(v,v)=='1'and 2^(6-v)or 0)end
return r:sub(u+1,u+1)
end)..({'','==','='})[#s%3+1])
end
end


local r=a.a()
local s=a.b()

local t=type(getscripthash)=="function"and getscripthash or nil
local u=type(decompile)=="function"and decompile or nil


local v=a.c()(function()return DateTime.now().UnixTimestampMillis/1000 end)
print=v:Recorder("Output",getgenv().print or print)
warn=v:Recorder("Warning",getgenv().warn or warn)



local function StripDecompilerBanner(w)
if typeof(w)~="string"then return w end
return(string.gsub(w,"^%s*%-%-[^\n]*[Dd]ecompiled[^\n]*\n","",1))
end

local w=getnilinstances or function()return{}end


local x=(
typeof(WebSocket)~="nil"and
typeof(WebSocket.connect)=="function"
)and(getgenv().DisableWebSocket~=true)


local function GenerateSessionGuid()
local y,z=pcall(function()
return j:GenerateGUID(false)
end)
if y and type(z)=="string"and z~=""then
return z
end
return tostring(os.clock()).."-"..tostring(math.random(1,1000000000))
end

local function GetClientIdentityKey()
local y=m.LocalPlayer
return table.concat({
tostring(game.PlaceId or 0),
tostring(game.JobId or""),
tostring(y and y.UserId or 0),
},":")
end

local function GetStableClientSessionId()
local y=GetClientIdentityKey()
if type(getgenv().MCP_ClientSessionId)~="string"or getgenv().MCP_ClientIdentityKey~=y then
getgenv().MCP_ClientSessionId=GenerateSessionGuid()
getgenv().MCP_ClientIdentityKey=y
end
return getgenv().MCP_ClientSessionId
end


local y
local function WaitForPlaceName()
if y then return end
local z=task.spawn(function()
local z,A=pcall(f.GetProductInfo,f,game.PlaceId)
if z then y=A.Name end
end)
local A=os.clock()+2
while coroutine.status(z)~="dead"and os.clock()<A do task.wait(0.05)end
end

local function GetRegistrationInfo()
local z=m.LocalPlayer
WaitForPlaceName()
return{
type="register",
username=z and z.Name or"Unknown",
userId=z and z.UserId or 0,
placeId=game.PlaceId,
jobId=game.JobId,
placeName=y or"Unknown",
sessionId=GetStableClientSessionId(),
}
end


local z=a.d(){
HttpService=j,
BridgeURL=b,
WebSocketAvailable=x,
GetRegistrationInfo=GetRegistrationInfo,
GuiService=l,
Encode=r,
}
local A=z.CreateBridge


local B=a.e()
local C=a.f()
local D=a.g()
local E=a.h()
local F=a.i()
local G=C.new()
local H=math.max(
1,
math.min(math.floor(tonumber(getgenv().MCP_ScriptMappingWorkers)or 24),64)
)
local I=a.j().new(
G,
H
)
local J=math.max(
5,
math.min(tonumber(getgenv().MCP_FailedScriptResyncInterval)or 30,600)
)
local K=a.k().new(G,{
IntervalSeconds=J,
MaxDelaySeconds=math.max(J,300),
BatchSize=math.max(
1,
math.min(math.floor(tonumber(getgenv().MCP_FailedScriptResyncBatchSize)or 8),32)
),
})
local L=a.l().new(
G,
K
)
local M=a.m(){
ScriptMappingPipeline=G,
HttpService=j,
BridgeURL=b,
JobStatus=L,
}
local N=a.n(){
ScriptMappingPipeline=G,
HttpService=j,
BridgeURL=b,
StripDecompilerBanner=StripDecompilerBanner,
base64_encode=q,
BuiltInDecompile=u,
GetScriptHash=t,
DecompilerAttemptState=E,
PreparedScript=F,
Concurrency=I,
}
local O=a.o(){
ScriptMappingPipeline=G,
WorkerPool=B,
UploadSession=D,
GenerateSessionGuid=GenerateSessionGuid,
CoreGui=g,
CorePackages=h,
ScriptContext=i,
getnilinstances=w,
WorkerCount=H,
Concurrency=I,
JobStatus=L,
FailedResync=K,
UploadClient=M,
DecompilerClient=N,
}
local P=M.StartUploadQueue
local function PublishScriptMappingStatus()
L:Publish()
end
local Q=O.StartScriptMapping
local R=O.StartFailedScriptResync
local S=O.ResetScriptMappingState
local T=O.ResumeDeferredScriptMappings
local U=O.GetScriptByDebugId
local V=O.QueueMappedScriptSource
local W=O.DecompileScriptSource a.z()

{
CreateBridge=A,
RecordBridgeEnded=z.RecordBridgeEnded,
ScriptMappingPipeline=G,
StartUploadQueue=P,
PublishScriptMappingStatus=PublishScriptMappingStatus,
ResetScriptMappingState=S,
StartScriptMapping=Q,
StartFailedScriptResync=R,
ResumeDeferredScriptMappings=T,
GetScriptByDebugId=U,
DecompileScriptSource=W,
QueueMappedScriptSource=V,
LogService=k,
GuiService=l,
Players=m,
TeleportService=n,
PathfindingService=o,
ReflectionService=p,
MarketplaceService=f,
RobloxReplicatedStorage=d,
VirtualInputManager=e,
Console=v,
Encode=r,
Resolve=s,
}