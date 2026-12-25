'use strict';
const {test}=require('node:test');
const assert=require('node:assert/strict');
const {createTrackClock}=require('../overlay.js');
const track=(position,extras={})=>({id:'track-1',playing:true,position,positionRaw:position,duration:180,positionProvider:'windows',...extras});
const near=(actual,expected)=>assert.ok(Math.abs(actual-expected)<0.001,`${actual} != ${expected}`);
test('repeated zero samples never reset at 2 seconds',()=>{
 const c=createTrackClock();c.update(track(0),0);
 for(let t=700;t<=9800;t+=700)near(c.update(track(0),t),t/1000);
 near(c.current(10000),10);
});
test('repeated nonzero snapshot continues advancing',()=>{
 const c=createTrackClock();c.update(track(42),0);
 c.update(track(42),700);c.update(track(42),2100);near(c.current(5000),47);
});
test('timestamp extrapolation and stale raw snapshots do not rewind',()=>{
 const c=createTrackClock();c.update(track(10),0);
 c.update(track(10.7,{positionRaw:10}),700);
 c.update(track(.03,{positionRaw:10}),2100);near(c.current(3000),13);
});
test('forward seek immediately resynchronizes',()=>{
 const c=createTrackClock();c.update(track(20),0);near(c.update(track(90),700),90);
});
test('backward seek confirmed by following advancing sample',()=>{
 const c=createTrackClock();c.update(track(40),0);
 near(c.update(track(10),700),40.7);
 near(c.update(track(10.7),1400),10.7);
});
test('one broken zero snapshot does not cause a rewind',()=>{
 const c=createTrackClock();c.update(track(40),0);
 near(c.update(track(0),700),40.7);
 near(c.update(track(41.4),1400),41.4);
});
test('matching PulseSync position supersedes broken Windows sample',()=>{
 const c=createTrackClock();c.update(track(0),0);
 near(c.update(track(60,{positionProvider:'pulse'}),700),60);
 near(c.update(track(0),1400),60.7);
});
test('new track and pause reset; duration capped',()=>{
 const c=createTrackClock();c.update(track(179),0);near(c.current(5000),180);
 near(c.update(track(0,{id:'track-2'}),5100),0);
 near(c.update(null,5200),0);near(c.update(track(16,{id:'track-2'}),8000),16);
});
