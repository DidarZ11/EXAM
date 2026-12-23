// Use only with the local Firebase emulators (project demo-nova).
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';

const db = 'http://127.0.0.1:8086/v1/projects/demo-nova/databases/(default)/documents/novaUsers';
async function register() {
  const response = await fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-key', {
    method: 'POST', headers: {'Content-Type':'application/json'},
    body: JSON.stringify({email:randomUUID()+'@example.com',password:randomUUID(),returnSecureToken:true}),
  });
  assert.equal(response.status,200);
  return response.json();
}
const owner = await register();
const other = await register();
async function check(user, method, path, expected, quantity){
  const response=await fetch(db+'/'+owner.localId+'/'+path,{
    method, headers:{'Content-Type':'application/json',...(user?{Authorization:'Bearer '+user.idToken}:{})},
    body:quantity==null?undefined:JSON.stringify({fields:{quantity:{integerValue:String(quantity)}}}),
  });
  assert.equal(response.status,expected,method+' '+path);
}
for(const section of ['cart','favorites']){
  const path=section+'/101';
  await check(owner,'PATCH',path,200,1);
  await check(owner,'GET',path,200);
  await check(owner,'GET',section,200);
  await check(owner,'PATCH',path,section==='cart'?200:403,2);
  await check(owner,'PATCH',path,403,0);
  await check(owner,'PATCH',path,403,100);
  for(const user of [null,other]){
    await check(user,'GET',path,403);
    await check(user,'GET',section,403);
    await check(user,'PATCH',path,403,1);
    await check(user,'DELETE',path,403);
  }
  await check(owner,'DELETE',path,200);
  await check(owner,'GET',path,404);
}
const me = db+'/'+owner.localId;
const recipient={name:{stringValue:'Demo'},city:{stringValue:'Almaty'}};
const order={...recipient,items:{arrayValue:{values:[{mapValue:{fields:{id:{integerValue:'106'},quantity:{integerValue:'1'},price:{integerValue:'100'}}}}]}},total:{integerValue:'100'}};
async function verify(user,url,method,body,expected){
  const res=await fetch(url,{method,headers:{'Content-Type':'application/json',...(user?{Authorization:'Bearer '+user.idToken}:{})},body:JSON.stringify(body)});
  assert.equal(res.status,expected,method+' '+url+' '+await res.text());
}
await verify(owner,me,'PATCH',{fields:recipient},200);
await verify(owner,me,'PATCH',{fields:{...recipient,admin:{booleanValue:true}}},403);
const commit=db.replace('/documents/novaUsers','/documents:commit');
const write={update:{name:me.split('/v1/')[1]+'/orders/demo',fields:order},updateTransforms:[{fieldPath:'createdAt',setToServerValue:'REQUEST_TIME'}]};
await verify(owner,commit,'POST',{writes:[write]},200);
await verify(owner,commit,'POST',{writes:[write]},403);
await verify(owner,me+'/orders/demo','DELETE',undefined,403);
await verify(owner,me+'/orders','GET',undefined,200);
for(const user of [null,other]){
  await verify(user,me,'GET',undefined,403);
  await verify(user,me,'PATCH',{fields:recipient},403);
  await verify(user,me+'/orders','GET',undefined,403);
  await verify(user,me+'/orders/demo','GET',undefined,403);
  await verify(user,commit,'POST',{writes:[{...write,update:{...write.update,name:write.update.name+'2'}}]},403);
}
const device = {update:{name:me.split('/v1/')[1]+'/devices/test',fields:{
  token:{stringValue:randomUUID()},language:{stringValue:'ru'}
}},updateTransforms:[{fieldPath:'updatedAt',setToServerValue:'REQUEST_TIME'}]};
await verify(owner,commit,'POST',{writes:[device]},200);
await verify(owner,me+'/devices/test','GET',undefined,200);
for(const user of [null,other]){
  await verify(user,me+'/devices/test','GET',undefined,403);
  await verify(user,commit,'POST',{writes:[device]},403);
  await verify(user,me+'/devices/test','DELETE',undefined,403);
}
await verify(owner,me+'/devices/test','DELETE',undefined,200);
console.log('Firestore emulator: 57 checks passed');

// Separate sessions, distinct items. Verify both the positive and negative cases.
const second = db+'/'+other.localId;
const secondOrder = structuredClone(write);
secondOrder.update.name = second.split('/v1/')[1]+'/orders/second';
secondOrder.update.fields.items.arrayValue.values[0].mapValue.fields.id.integerValue = '1191';
await verify(other,commit,'POST',{writes:[secondOrder]},200);
for(const [session,root,foreign,id] of [[owner,me,second,'106'],[other,second,me,'1191']]){
  for(const section of ['favorites','cart']){
    await verify(session,root+'/'+section+'/'+id,'PATCH',{fields:{quantity:{integerValue:'1'}}},200);
  }
}
for(const [session,root,foreign,id] of [[owner,me,second,'106'],[other,second,me,'1191']]){
  for(const section of ['favorites','cart','orders']){
    await verify(session,foreign+'/'+section,'GET',undefined,403);
    const response=await fetch(root+'/'+section,{headers:{Authorization:'Bearer '+session.idToken}});
    const {documents}=await response.json();
    assert.equal(documents.length,1);
    const value=section==='orders'?documents[0].fields.items.arrayValue.values[0].mapValue.fields.id.integerValue:documents[0].name.split('/').at(-1);
    assert.equal(value,id);
  }
}
console.log('Two users: independent favorites, carts and purchases verified');

const reviews = db.replace('/novaUsers','/novaReviews/123/entries');
const review = {
  update: {name: reviews.split('/v1/')[1]+'/'+owner.localId, fields: {
    stars: {integerValue:'5'}, text: {stringValue:'Хороший экран'}
  }},
  updateTransforms: [{fieldPath:'updatedAt',setToServerValue:'REQUEST_TIME'}],
};
const post = (user, data, status) => verify(user,commit,'POST',{writes:[data]},status);
await post(owner,review,200);
review.update.fields.stars.integerValue='4';
await post(owner,review,200);
for (const visitor of [null,other]) {
  await verify(visitor,reviews,'GET',undefined,200);
  await post(visitor,review,403);
  await verify(visitor,reviews+'/'+owner.localId,'DELETE',undefined,403);
}
for (const invalid of [{stars:{integerValue:'0'}},{stars:{integerValue:'6'}},
    {text:{stringValue:'  '}},{text:{stringValue:'x'.repeat(801)}},{email:{stringValue:'hidden'}}]) {
  await post(owner,{...review,update:{...review.update,fields:{...review.update.fields,...invalid}}},403);
}
await post(other,{...review,update:{...review.update,name:reviews.split('/v1/')[1]+'/'+other.localId}},200);
const page=await (await fetch(reviews)).json();
assert.equal(page.documents.length,2);
assert.equal(page.documents[0].fields.text.stringValue,'Хороший экран');
await verify(owner,reviews+'/'+owner.localId,'DELETE',undefined,200);
console.log('Public reviews: two authors, guest reads, edits, validation and deletion verified');
