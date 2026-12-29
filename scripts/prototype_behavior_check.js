// Run inside prototype.html page context (agent-browser eval / CDP Runtime.evaluate).
// Not runnable with plain `node`: it uses page globals (phone, go, action, ...).
// Updated 2026-12-29 for the finalized design sync (204dp tabbar, straight
// draggable tonearm, seven Chinese-color palettes, settings + playback page).
(async()=>{
const wait=ms=>new Promise(r=>setTimeout(r,ms));
const out={};
phone.classList.remove('narrow','large','reduced');phone.style.width='';playbackMode='sequence';reduceMotion=false;page.scrollTop=0;permissionState='undecided';current='onboarding';overlay={kind:'permission'};viewState='default';apMode='system';apPalette='qingyu';apPrevPalette='qingyu';customIdx=10;pbAutoPlay=false;pbSkipError=true;pbAutoLyrics=false;pbTransition='natural';pbTransSec=3;fadeEnabled=false;fadeSec=2;noiseEnabled=false;noiseLevel=30;render();
out.startupPrompt=permissionState==='undecided'&&!!document.querySelector('[role=alertdialog]');
action('deny-permission');out.deniedShowsOnboarding=current==='onboarding'&&!document.querySelector('[role=alertdialog]');
action('scan');action('grant-permission');out.grantScansLibrary=current==='library'&&permissionState==='granted';
await wait(60);
const nav=document.getElementById('nav'),bg=document.getElementById('navActiveBg');
out.tabbar204=Math.round(nav.getBoundingClientRect().width)===204;
out.activeBg=bg.style.left==='3px'&&Math.round(bg.getBoundingClientRect().width)===66&&Math.round(nav.getBoundingClientRect().height)===58;
document.getElementById('navRight').click();await wait(800);
out.tabSwitchMine=current==='mine'&&bg.style.left==='135px';
const wasPlaying=playing;discEl.click();await wait(120);
out.rootDiscOpensPlayer=current==='player'&&playing===wasPlaying;
playing=false;go('mine');await wait(180);discEl.click();await wait(120);
out.pausedDiscOpensPlayer=current==='player'&&playing===false;playing=true;
go('player');await wait(1600);
out.tonearmPlaying=!!document.getElementById('tonearmArm')&&armAngle<2&&armAngle>-8;
action('play');await wait(1600);
out.tonearmPaused=playing===false&&armAngle>8;
document.querySelector('[data-vinyl-toggle]').click();await wait(300);
out.discTogglePlays=playing===true;
const modes=[];for(let i=0;i<5;i++){modes.push(playbackMode);action('playback-mode')}out.modeCycle=modes.join(',')==='sequence,shuffle,list,one,sequence';
out.noToast=document.querySelectorAll('.snackbar').length===0;
out.spin=getComputedStyle(discEl.querySelector('.disc-cover img')).animationDuration==='24s';
go('appearance');await wait(120);
out.paletteDots=document.querySelectorAll('[data-ap-color]').length===8;
out.defaultPalette=apPalette==='qingyu'&&apMode==='system';
document.querySelector('[data-ap-color=custom]').click();await wait(120);
out.customStrip=document.querySelectorAll('.seg-cell').length===24&&!!document.querySelector('[data-custom-name]');
document.querySelector('[data-ap-color=zhuxian]').click();await wait(120);
out.paletteSwitch=apPalette==='zhuxian';
document.querySelector('[data-wall-switch]').click();await wait(120);
out.wallpaperOn=apPalette==='wallpaper';
document.querySelector('[data-wall-switch]').click();await wait(120);
out.wallpaperRestores=apPalette==='zhuxian';
document.querySelector('[data-ap-color=qingyu]').click();await wait(60);
go('settings');await wait(120);
const text=document.getElementById('page').innerText;
out.settingsGroups=text.includes('个性化与语言')&&text.includes('播放体验')&&text.includes('数据与备份')&&text.includes('关于与开源许可');
out.languageThree=document.querySelectorAll('[data-lang]').length===3&&!text.includes('繁體')&&!text.includes('多语言');
out.appearanceNote=text.includes('跟随系统 · 默认 · 青玉案');
out.playbackNote=text.includes('过渡 · 自然衔接');
out.backupBeforeAbout=text.indexOf('本地备份与恢复')<text.indexOf('关于与开源许可')&&text.indexOf('本地备份与恢复')>text.indexOf('外观');
out.settingsNoNav=!nav.classList.contains('mode-tabbar');
go('playback');await wait(120);
out.playbackDefaults=pbAutoPlay===false&&pbSkipError===true&&pbAutoLyrics===false&&pbTransition==='natural'&&fadeEnabled===false&&noiseEnabled===false;
out.transitionCards=document.querySelectorAll('[data-pb-trans]').length===5;
out.noSliderWhenOff=!document.querySelector('[data-pb-range=fade]')&&!document.querySelector('[data-pb-range=noise]')&&!document.querySelector('[data-pb-range=trans]');
out.lyricsPendingDisabled=document.querySelector('[data-pb-switch=autoLyrics]').disabled&&!document.querySelector('input[type=password]');
out.transitionPendingDisabled=[...document.querySelectorAll('[data-pb-trans]')].filter(b=>b.disabled).length===4&&!document.querySelector('[data-pb-trans=off]').disabled;
out.noisePendingDisabled=document.querySelector('[data-pb-switch=noise]').disabled;
document.querySelector('[data-pb-trans=off]').click();await wait(80);
out.offTransitionSelectable=pbTransition==='off';
document.querySelector('[data-fade-switch]').click();await wait(120);
out.fadeSliderExpands=!!document.querySelector('[data-pb-range=fade]');
document.querySelector('[data-fade-switch]').click();await wait(60);
go('appearance');await wait(60);
document.getElementById('narrowBtn').click();document.getElementById('fontBtn').click();await wait(120);
out.narrowLargeNoOverflow=phone.scrollWidth<=phone.getBoundingClientRect().width+1;
document.getElementById('narrowBtn').click();document.getElementById('fontBtn').click();

// 2026-12-29: artists/albums B gallery + Spotify-style detail
go('artists');await wait(150);
out.artistGrid3=getComputedStyle(document.querySelector('.artist-grid')).gridTemplateColumns.split(' ').length===3&&Math.round(document.querySelector('.artist-img').getBoundingClientRect().width)===84;
out.artistHeader=!document.getElementById('page').innerText.includes('/artists')&&!!document.querySelector('.browse-search');
go('albums');await wait(150);
out.albumGrid2=getComputedStyle(document.querySelector('.album-grid')).gridTemplateColumns.split(' ').length===2&&getComputedStyle(document.querySelector('.album-img')).borderRadius==='18px';
albumName='七里香（精选集）';go('album-detail');await wait(250);
out.albumDetailNums=[...document.querySelectorAll('.ds-num')].map(e=>e.textContent).join(',')==='1,2,3';
out.detailNoDuration=!document.querySelector('#page .duration');
out.playAllFlat=Math.round(document.querySelector('.da-playall').getBoundingClientRect().height)===38;
artistName='周杰伦';go('artist-detail');await wait(250);
document.querySelector('[data-detail-multi]').click();await wait(150);
out.multiZeroNoCount=!document.querySelector('.da-selcount')&&[...document.querySelectorAll('.df-btn')].every(b=>b.disabled);
out.multiNavHidden=getComputedStyle(document.getElementById('nav')).display==='none';
document.querySelector('[data-dsel]').click();await wait(150);
const saC=document.querySelector('.da-selectall .sel-circle').getBoundingClientRect(),rowC=document.querySelector('[data-dsel] .sel-circle').getBoundingClientRect();
out.selectAllAligned=Math.abs((saC.left+saC.width/2)-(rowC.left+rowC.width/2))<0.6;
out.pickedNoBg=getComputedStyle(document.querySelector('[data-dsel]')).backgroundColor==='rgba(0, 0, 0, 0)';
out.countShown=document.querySelector('.da-selcount')?.innerText.includes('已选 1 首');
const dfW=[...document.querySelectorAll('.df-btn')].map(b=>b.getBoundingClientRect().width);
out.floatbarQuarters=dfW.length===4&&Math.max(...dfW)-Math.min(...dfW)<1;
document.querySelector('[data-detail-confirm]').click();await wait(150);
out.confirmExitsMulti=!detailMulti&&!!document.querySelector('[data-detail-multi]');

go('favorites');await wait(250);
out.favTile160=Math.round(document.querySelector('.dh-tile').getBoundingClientRect().width)===160&&document.querySelector('.dh-meta').innerText.includes('歌单 ·');
out.favNoRouteNoDuration=!document.getElementById('page').innerText.includes('/favorites')&&!document.querySelector('#page .duration');
document.querySelector('[data-detail-multi]').click();await wait(150);
out.favFloatbar=[...document.querySelectorAll('.df-btn')].map(b=>b.innerText.trim()).join('/')==='加入播放列表/加入歌单/取消收藏/删除';
out.favNavHidden=getComputedStyle(document.getElementById('nav')).display==='none';
document.querySelector('[data-detail-confirm]').click();await wait(120);

startTrackEdit(TRACKS[0].id);await wait(250);
out.editCover160=Math.round(document.querySelector('.te-cover').getBoundingClientRect().width)===160&&Math.round(document.querySelector('.te-badge').getBoundingClientRect().width)===20;
out.editSaveFlat=Math.round(document.querySelector('.te-save').getBoundingClientRect().height)===40&&!document.getElementById('page').innerText.includes('/tracks/');
out.editNavHidden=getComputedStyle(document.getElementById('nav')).display==='none';
document.querySelector('.te-lyric-entry').click();await wait(200);
out.lyricSheet=!!document.querySelector('.lyric-sheet')&&!!document.getElementById('editLyrics');
overlay=null;render();await wait(80);

permissionState='granted';current='library';overlay=null;render();
out.allPass=Object.values(out).every(v=>v===true);
return JSON.stringify(out);
})()
