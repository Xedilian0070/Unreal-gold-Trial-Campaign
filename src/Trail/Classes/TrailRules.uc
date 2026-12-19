class TrailRules extends GameRules;
var TrailScout Guard;
var Pawn Leader;
var bool Started,Enabled,HasDeployed;
var vector Home;
var float Retry;
var int Extras,Groups;
var vector Centers[10];
var string MapID;
var vector TrailPos[32];
var int Head,Stored;
function Remember(){
 if(Leader==None || Leader.Health<1) return;
 if(Stored>0 && VSize(Leader.Location-TrailPos[Head])<95) return;
 Head=(Head+1)%32;
 TrailPos[Head]=Leader.Location;
 if(Stored<32) Stored++;
}
function bool Waypoint(out vector Dest){
 local int J;
 local vector V;
 for(J=0;J<Stored;J++){
  V=TrailPos[(Head+32-J)%32];
  if(VSize(V-Guard.Location)>76 && Guard.PointReachable(V)){
   Dest=V;return true;
  }
 }
 return false;
}
function Lost(){
 Guard=None;Retry=Level.TimeSeconds+6;
 if(PlayerPawn(Leader)!=None) PlayerPawn(Leader).ClientMessage("Scout down. Reinforcements at the level entrance in 6 seconds.");
}
function bool Deploy(vector Center,bool BringBack){
 local vector V,H,N;
 local int J;
 local rotator R;
 local Actor Floor;
 for(J=0;J<17;J++){
  R.Yaw=J*8192;
  V=Center+vector(R)*(96+48*(J/8));
  if(J==16) V=Center;
  if(!FastTrace(V,Center)) continue;
  Floor=Trace(H,N,V-vect(0,0,125),V,false);
  if(Floor==None || N.Z<0.65) continue;
  V=H+vect(0,0,41);
  if(VSize(V-Leader.Location)<58) continue;
  if(BringBack){
   if(Guard.SetLocation(V)){ Guard.SetMovementPhysics();return true; }
  }else{
   Guard=Spawn(class'TrailScout',,,V,Leader.Rotation);
   if(Guard!=None){
    Guard.Start(Leader,Self);
    HasDeployed=true;
    Log("Trail: scout deployed at"@Guard.Location);
    return true;
   }
  }
 }
 return false;
}
function bool Rejoin(){
 if(Leader==None || Guard==None || (Leader.Physics!=PHYS_Walking && Leader.Physics!=PHYS_None) || Leader.Region.Zone.bPainZone) return false;
 if(VSize(Leader.Location-Guard.Location)<280 && FastTrace(Leader.Location,Guard.Location)) return false;
 return Deploy(Leader.Location,true);
}
function AttachToPlayer(Pawn P,bool B){
 local PlayerStart S;
 local float D;
 if(P==None) return;
 Leader=P;Enabled=B;
 if(Started) return;
 Started=True;
 if(Level.Game.GameRules==None) Level.Game.GameRules=Self;
 else Level.Game.GameRules.AddRules(Self);
 Home=P.Location;
 D=1000000;
 foreach AllActors(class'PlayerStart',S)
  if(S.bSinglePlayerStart && S.bEnabled && VSize(S.Location-P.Location)<D){
   Home=S.Location; D=VSize(S.Location-P.Location);
  }
 MapID=Caps(string(Level.Outer.Name));
 Stock();
 Log("Trail: supplies"@Extras@"in"@MapID@"start"@Home);
 Retry=Level.TimeSeconds+1;
 SetTimer(1,true);
}
function Timer(){
 if(!Enabled){
  if(Guard!=None) Guard.Destroy();
  Guard=None;return;
 }
 if(Leader==None || Leader.Health<1 || Level.TimeSeconds<Retry) return;
 if(Guard!=None && !Guard.bDeleteMe && Guard.Health>0) return;
 if(Leader.IsInState('PlayerWaking') || Leader.IsInState('PlayerDying')) return;
 if(Level.Game.IsA('VRikersGame') && Leader.Weapon==None) return;
 if(!HasDeployed && Deploy(Leader.Location,false)) return;
 if(!Deploy(Home,false)) Retry=Level.TimeSeconds+1;
}
function bool Supply(class<Inventory> K, vector Center, optional bool Drop){
 local vector V,H,N;
 local rotator R;
 local int J;
 local Inventory I,X;
 local bool Full;
 for(J=0;J<16;J++){
  R.Yaw=J*8192;
  V=Center+vector(R)*(57+34*(J/8))+vect(0,0,20);
  if(!FastTrace(V,Center)) continue;
  if(Trace(H,N,V-vect(0,0,145),V,false)==None || N.Z<0.7) continue;
  V=H+vect(0,0,1)*(K.Default.CollisionHeight+2);
  if(!FastTrace(V,Center) || Abs(V.Z-Center.Z)>78) continue;
  Full=false;
  foreach RadiusActors(class'Inventory',X,43,V)
   if(X.Owner==None && !X.bHidden){Full=true;break;}
  if(Full) continue;
  I=Spawn(K,,'TrailSupply',V);
  if(I==None) continue;
  if(I.Region.Zone.bPainZone || I.Region.Zone.bKillZone){I.Destroy();continue;}
  I.RespawnTime=0;
  if(Drop) I.LifeSpan=90;
  Extras++;
  return true;
 }
 return false;
}
function NotifyKilled(Pawn Killed,Pawn Killer,name DamageType){
 local float Roll;
 if(Killed==None || Leader==None || Killer!=Leader || ScriptedPawn(Killed)==None) return;
 if(Killed.IsA('Nali') || Killed.IsA('Cow') || Killed.IsA('Bird1') || Killed.IsA('NaliRabbit') || Killed.IsA('BiterFish') || Killed.IsA('Fly')) return;
 if(Killed.Event!='' && !Killed.IsA('Warlord')){
  if(Killed.IsA('Skaarj') || Killed.IsA('Krall')) Supply(class'StingerAmmo',Killed.Location,true);
  else if(Killed.IsA('Mercenary') || Killed.IsA('Brute')) Supply(class'ShellBox',Killed.Location,true);
 }
 Roll=FRand();
 if(Roll<0.05) Supply(class'Armor',Killed.Location,true);
 else if(Roll<0.25) Supply(class'Health',Killed.Location,true);
}
function bool Cluster(Inventory I,bool Special){
 local int J,Was;
 local class<Inventory> K;
 if(I==None || I.Owner!=None || I.bHidden || I.Tag=='TrailSupply' || Groups>=9) return false;
 for(J=0;J<Groups;J++) if(VSize(Centers[J]-I.Location)<380) return false;
 Was=Extras;
 if(Ammo(I)!=None) K=I.Class;
 else if(Weapon(I)!=None) K=Weapon(I).AmmoName;
 if(K==None || K==class'DefaultAmmo' || K==class'NullAmmo'){
  K=class'ShellBox';
  if(MapID!="NYLEVE" && MapID!="DIG" && MapID!="DUG" && MapID!="PASSAGE"){
   if(Groups==1) K=class'ASMDAmmo';
   if(Groups==2) K=class'RocketCan';
   if(Groups==3) K=class'FlakBox';
  }
 }
 Supply(K,I.Location);
 if(Special){
  if(K==class'ShellBox' && MapID!="NYLEVE") Supply(class'StingerAmmo',I.Location);
  else Supply(class'ShellBox',I.Location);
  Supply(class'Health',I.Location);
 }
 if(Extras==Was) return false;
 Centers[Groups++]=I.Location;
 return true;
}
function Stock(){
 local Inventory I;
 local int Count;
 local name Anchor;
 if(Level.Game.IsA('VRikersGame')) return;
 switch(MapID){
 case "DIG":Anchor='WeaponPowerUp0';break;
 case "DUG":Anchor='Amplifier0';break;
 case "CHIZRA":Anchor='StingerAmmo4';break;
 case "BLUFF":Anchor='Eightball0';break;
 case "RUINS":Anchor='RocketCan6';break;
 case "SKYBASE":Anchor='Health0';break;
 case "SKYTOWN":Anchor='Clip2';break;
 case "NALIC2":Anchor='ASMDAmmo0';break;
 case "TOXIC":Anchor='Health11';break;
 case "NYLEVE":Anchor='SuperHealth0';break;
 case "PASSAGE":Anchor='SuperHealth1';break;
 }
 if(Anchor!='') foreach AllActors(class'Inventory',I) if(I.Name==Anchor){Cluster(I,true);break;}
 foreach AllActors(class'Inventory',I){
  if(Groups>=4) break;
  if(I.IsA('WeaponPowerUp') || I.IsA('SuperHealth') || I.IsA('ShieldBelt') || I.IsA('Amplifier') || I.IsA('Armor')) Cluster(I,true);
 }
 foreach AllActors(class'Inventory',I){
  if(Groups>=8) break;
  if(I.Tag=='TrailSupply' || I.Owner!=None || I.bHidden) continue;
  if(Weapon(I)!=None || Ammo(I)!=None){
   Count++;
   if(Weapon(I)!=None || Count%3==1) Cluster(I,false);
  }
 }
}

defaultproperties
{
 bHandleDeaths=True
}
