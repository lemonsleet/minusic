// Run with agent-browser eval -b <base64>. Returns behavioral assertions.
(async()=>{
const wait=ms=>new Promise(r=>setTimeout(r,ms));
const out={};
// Idempotent reset: always exercise the cold-start permission branch first.
phone.classList.remove('narrow','large','reduced');phone.style.width='';playbackMode='sequence';reduceMotion=false;page.scrollTop=0;permissionState='undecided';current='onboarding';overlay={kind:'permission'};viewState='default';render();
out.startupPrompt=permissionState==='undecided'&&!!document.querySelector('[role=alertdialog]');
action('deny-permission');out.deniedShowsOnboarding=current==='onboarding'&&!document.querySelector('[role=alertdialog]');
action('scan');action('grant-permission');out.grantScansLibrary=current==='library'&&permissionState==='granted';
go('settings');await wait(60);
out.detailPlayNoNav=discEl.getAttribute('data-action')==='play'&&!discEl.hasAttribute('data-go');
out.detailEmptySlot=document.getElementById('navRight').disabled&&document.getElementById('navRight').tabIndex===-1;
const before=playing;go('player');await wait(300);out.enterKeepsPlaying=playing===before;
out.playerSlots=document.getElementById('navLeft').innerText===''&&document.getElementById('navRight').innerText===''&&document.getElementById('navLeft').dataset.action==='previous'&&document.getElementById('navRight').dataset.action==='next';
const l=document.getElementById('navLeft').getBoundingClientRect(),d=discEl.getBoundingClientRect(),r=document.getElementById('navRight').getBoundingClientRect(),times=document.querySelector('.times').getBoundingClientRect();
out.transport48=l.width===48&&l.height===48&&r.width===48&&r.height===48;
out.transportAligned=Math.abs(l.y+l.height/2-(d.y+d.height/2))<=1&&Math.abs(r.y+r.height/2-(d.y+d.height/2))<=1;
out.progressGap=Math.abs((d.top-times.bottom)-56)<=8;
const modes=[];for(let i=0;i<5;i++){modes.push(playbackMode);action('playback-mode')}out.modeCycle=modes.join(',')==='sequence,shuffle,list,one,sequence';
queueUndo.next=true;queueUndo.add=true;
notify('已设为下一首播放，可撤销',{type:'queue-next'});
notify('已添加到队列末尾，可撤销',{type:'queue-add'});
action('undo-feedback');
out.undoOnlyLast=queueUndo.next===true&&queueUndo.add===false;
favorite=false;action('favorite');const favOn=favorite;action('undo-feedback');out.undoFavorite=favOn===true&&favorite===false;
notify('设计演示：备份已生成');out.nonUndoableHasNoButton=!document.querySelector('#playerFeedback [data-action=undo-feedback]');
out.noToast=document.querySelectorAll('.snackbar').length===0;
out.spin=getComputedStyle(discEl.querySelector('.disc-cover img')).animationDuration==='24s';
go('settings');await wait(250);
const text=document.getElementById('page').innerText;
go('track-info');await wait(60);out.trackInfoSources=!!document.querySelector('[data-go=sources]');go('sources');await wait(60);out.trackInfoSourceBack=document.querySelector('.back')?.dataset.go==='track-info';
permissionState='denied-permanent';current='onboarding';overlay=null;render();out.permanentSettings=!!document.querySelector('[data-action=system-settings]');
permissionState='granted';current='library';overlay=null;render();out.grantedNoPrompt=!document.querySelector('[role=alertdialog]');
go('settings');await wait(60);
out.settingsSimplified=!text.includes('来源与扫描')&&!text.includes('过滤 30')&&!text.includes('后台播放')&&!text.includes('减少动态')&&!document.querySelector('[data-go=sources]');
out.backupBeforeAbout=text.indexOf('本地备份与恢复')<text.indexOf('关于与第三方许可')&&text.indexOf('本地备份与恢复')>text.indexOf('外观');
document.getElementById('narrowBtn').click();document.getElementById('fontBtn').click();await wait(60);
out.narrowLargeNoOverflow=phone.scrollWidth<=phone.getBoundingClientRect().width+1;
go('player');await wait(300);out.largePlayerGaps={};for(const width of [360,390,480]){phone.style.width=width+'px';page.scrollTop=0;render();adjustPlayerSpacing();await wait(100);page.scrollTop=page.scrollHeight;await wait(60);page.scrollTop=page.scrollHeight;await wait(20);const dd=discEl.getBoundingClientRect(),tt=document.querySelector('.times').getBoundingClientRect();out.largePlayerGaps[width]=Math.round(dd.top-tt.bottom)}out.largePlayerSpacing=Object.values(out.largePlayerGaps).every(g=>Math.abs(g-56)<=8);phone.style.width='';
return JSON.stringify(out);
})()