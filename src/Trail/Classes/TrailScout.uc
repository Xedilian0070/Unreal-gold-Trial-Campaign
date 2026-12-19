class TrailScout extends Pawn;
var Pawn Lead;
var TrailRules Team;
var float LastShot;
var vector Detour;
var vector Previous;
var int Stuck;
var actor Goal;
function PreSetMovement(){
 Super.PreSetMovement();
 bCanSwim=True;
 bCanOpenDoors=True;
 bCanJump=True;
 bCanWalk=True;
}
function Start(Pawn L,TrailRules T){
 Lead=L;Team=T;
 Mesh=class'MaleThree'.Default.Mesh;
 Skin=class'MaleThree'.Default.Skin;
 Weapon=Spawn(class'AutoMag',self);
 if(Weapon!=None){Weapon.SetCollision(false,false,false);Weapon.bHidden=True;Weapon.SetPhysics(PHYS_None);Weapon.GotoState('');}
 SetPhysics(PHYS_Falling);
 Previous=Location;
 SetTimer(0.25,true);
 GotoState('Escort');
}
function PlayFootStep(){}
function SetMovementPhysics(){
 if(Region.Zone.bWaterZone) SetPhysics(PHYS_Swimming);
 else SetPhysics(PHYS_Falling);
}
function ZoneChange(ZoneInfo Z){
 if(Z.bWaterZone) SetPhysics(PHYS_Swimming);
 else if(Physics==PHYS_Swimming) SetPhysics(PHYS_Falling);
}
function Died(Pawn Killer,name Kind,vector Hit){
 if(Health>0) Health=0;
 if(Team!=None) Team.Lost();
 Destroy();
}
function Destroyed(){
 if(Weapon!=None){Weapon.Destroy();Weapon=None;}
 Super.Destroyed();
}
function TakeDamage(int Damage,Pawn By,vector Hit,vector Mom,name Kind){
 if(By==Lead || By==self || Health<=0) return;
 Super.TakeDamage(Damage,By,Hit,Mom,Kind);
}
function DoAnim(name Seq){
 if(AnimSequence!=Seq || !IsAnimating()) LoopAnim(Seq,1,0.12);
}
function Timer(){
 local Pawn Q,Best;
 local vector A,B,H,N;
 local float Dist,Score;
 local Actor First;
 if(Lead==None || Lead.bDeleteMe || Lead.Health<=0 || Team==None){Destroy();return;}
 Team.Remember();
 if(VSize(Location-Lead.Location)>240){
  if(VSize(Location-Previous)<9) Stuck++; else Stuck=0;
  if(Stuck>6) MoveTimer=-1;
  if(Stuck>=56 && Team.Rejoin()){Stuck=0;MoveTimer=-1;}
 }else Stuck=0;
 Previous=Location;
 if(Physics==PHYS_Swimming) DoAnim('SwimSm');
 else if(Physics==PHYS_Falling) DoAnim('JumpSmFr');
 else if(VSize(Velocity)>25) DoAnim('RunSm');
 else DoAnim('Breath1');
 if(VSize(Location-Lead.Location)>1450 || Level.TimeSeconds-LastShot<0.49) return;
 A=Location+vect(0,0,1)*BaseEyeHeight;
 Score=1450;
 for(Q=Level.PawnList;Q!=None;Q=Q.NextPawn){
  if(ScriptedPawn(Q)==None || Q.Health<=0 || Q.bDeleteMe || Q.bHidden || !Q.bProjTarget) continue;
  if(Q.Enemy!=Lead && Q.Enemy!=self) continue;
  if(Q.IsA('Nali') || Q.IsA('Cow') || Q.IsInState('Mutilating') || Q.IsInState('TriggerAlarm') || Q.IsInState('AlarmPaused')) continue;
  Dist=VSize(Q.Location-A);
  if(Dist>=Score) continue;
  First=Trace(H,N,Q.Location,A,true);
  if(First==Q){Best=Q;Score=Dist;}
 }
 if(Best==None) return;
 B=Best.Location-A;
 DesiredRotation=rotator(B);
 ViewRotation=DesiredRotation;
 if((vector(Rotation) dot Normal(B))<0.55){if(VSize(Location-Lead.Location)<420) MoveTimer=-1;return;}
 if(VSize(Velocity)<25) PlayAnim('StillSmFr',1,0.05);
 else PlayAnim('RunSmFr',1,0.05);
 LastShot=Level.TimeSeconds;
 PlaySound(class'AutoMag'.Default.FireSound,SLOT_Interact,0.8);
 First=Trace(H,N,Best.Location,A,true);
 if(First==Best) Best.TakeDamage(12,Lead,H,Normal(B)*800,'shot');
}
auto state Escort{
 ignores SeePlayer,HearNoise;
 function HitWall(vector HitNormal, actor Wall){
  MoveTimer=-1;
  if(Physics==PHYS_Walking && Stuck>2){Velocity.Z=JumpZ; SetPhysics(PHYS_Falling);}
 }
Begin:
 Sleep(0.1);
 if(Lead==None || Lead.Health<=0) {Destroy();Stop;}
 if(VSize(Location-Lead.Location)<160 && FastTrace(Lead.Location,Location)){
  Acceleration=vect(0,0,0);
  Sleep(0.16);
  Goto('Begin');
 }
 if(Physics==PHYS_Falling){Sleep(0.12);Goto('Begin');}
 Goal=None;
 if(ActorReachable(Lead)) Goal=Lead;
 else Goal=FindPathToward(Lead);
 if(Goal!=None){
  if(Goal==Lead) MoveTo(Lead.Location+Normal(Location-Lead.Location)*105,1.0);
  else MoveToward(Goal,1.0);
 }else if(Team!=None && Team.Waypoint(Detour)) MoveTo(Detour,1.0);
 else Sleep(0.25);
 Goto('Begin');
}

defaultproperties
{
 bIsHuman=True
 GroundSpeed=405.0
 WaterSpeed=275.0
 AccelRate=2000.0
 MaxStepHeight=30.0
 BaseEyeHeight=27.0
 Health=110
 Intelligence=BRAINS_Human
 MenuName="Scout"
 DrawType=DT_Mesh
 Mesh=LodMesh'UnrealI.Male3'
 CollisionRadius=17.0
 CollisionHeight=39.0
 bBlockPlayers=False
 RotationRate=(Pitch=24000,Yaw=65535,Roll=0)
}
