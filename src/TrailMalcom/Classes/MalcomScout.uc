// Original escort behaviour for the existing 227i Trail Campaign companion.
// No UT code or assets are needed.
class MalcomScout extends TrailScout;

var Pawn Threat;
var vector LastLeadGround, TakeoffPoint, LandingPoint;
var vector JumpTarget, SideStep, FollowPoint;
var bool LeadWasGrounded, LeadJumped, JumpReady, PlannedJump, HasStep;
var float JumpExpires, NextJump, LastScan, NextWeapon, NextDodge;
var float FireInterval, LastMessage;
var int ShotDamage, AttackRange;

simulated function string GetHumanName()
{
 return "Malcom";
}

function Start(Pawn L, TrailRules T)
{
 Super.Start(L,T);
 GroundSpeed=480;
 WaterSpeed=315;
 AccelRate=2850;
 JumpZ=410;
 AirControl=0.35;
 bCanDoSpecial=True;
 bCanJump=True;
 bCanSwim=True;
 bCanOpenDoors=True;
 RotationRate.Yaw=40000;
 LastLeadGround=L.Location;
 LastMessage=Level.TimeSeconds;
 LeadWasGrounded=(L.Physics==PHYS_Walking);
 SetTimer(0.20,true);
}

function vector Flat(vector V)
{
 V.Z=0;
 return V;
}

// Remember real player takeoffs and landings, not arbitrary midair positions.
function ObserveLeader()
{
 local bool Grounded;
 Grounded=(Lead.Physics==PHYS_Walking);
 if(Grounded)
 {
  if(LeadJumped)
  {
   LandingPoint=Lead.Location;
   JumpReady=(VSize(Flat(LandingPoint-TakeoffPoint))>85
       && VSize(Flat(LandingPoint-TakeoffPoint))<460
       && LandingPoint.Z-TakeoffPoint.Z<100
       && LandingPoint.Z-TakeoffPoint.Z> -150);
   JumpExpires=Level.TimeSeconds+12;
   LeadJumped=False;
  }
  LastLeadGround=Lead.Location;
 }
 else if(LeadWasGrounded && Lead.Physics==PHYS_Falling && Lead.Velocity.Z>70)
 {
  TakeoffPoint=LastLeadGround;
  LeadJumped=True;
 }
 if(Lead.Physics==PHYS_Swimming) LeadJumped=False;
 LeadWasGrounded=Grounded;
 if(JumpReady && Level.TimeSeconds>JumpExpires) JumpReady=False;
}

// Test the landing surface, slope and hazardous zones before committing.
function bool SafeLanding(vector P)
{
 local vector H,N;
 local PointRegion R;
 if(Trace(H,N,P-vect(0,0,112),P+vect(0,0,20),false)==None || N.Z<0.63)
  return false;
 if(Abs(P.Z-(H.Z+CollisionHeight))>105) return false;
 R=Level.GetLocZone(H+vect(0,0,42));
 return R.Zone!=None && !R.Zone.bPainZone && !R.Zone.bKillZone;
}

// A deliberate forward jump.  Check headroom, the high part of the
// arc, and the floor beyond the obstacle; never leap into a blind drop.
function bool TryJump(vector P)
{
 local vector D,Middle,EndPt,H,N,Ext,High;
 local float Dist,TravelSpeed;
 if(Physics!=PHYS_Walking || Level.TimeSeconds<NextJump
     || Mover(Base)!=None || Region.Zone.bWaterZone) return false;
 D=Flat(P-Location);
 Dist=VSize(D);
 if(Dist<90 || Dist>390 || P.Z-Location.Z>91 || P.Z-Location.Z< -105)
  return false;
 D=Normal(D);
 if(!SafeLanding(P)) return false;
 Ext.X=CollisionRadius*0.70;
 Ext.Y=Ext.X;
 Ext.Z=CollisionHeight*0.88;
 High=Location+vect(0,0,74);
 Middle=High+D*(Dist*0.42);
 EndPt=P+vect(0,0,50);
 if(Trace(H,N,High,Location,false,Ext)!=None) return false;
 if(Trace(H,N,Middle,High,false,Ext)!=None) return false;
 if(Trace(H,N,EndPt,Middle,false,Ext)!=None) return false;
 if(Trace(H,N,P,EndPt,false,Ext)!=None) return false;
 TravelSpeed=FClamp(Dist*1.18,145,GroundSpeed);
 JumpTarget=P;
 PlannedJump=True;
 NextJump=Level.TimeSeconds+1.05;
 SetPhysics(PHYS_Falling);
 Velocity=D*TravelSpeed;
 Velocity.Z=JumpZ;
 DesiredRotation=rotator(D);
 ViewRotation=DesiredRotation;
 MoveTimer=-1;
 return true;
}

function bool ChooseStep(vector P)
{
 local vector D,S,Pt;
 local int I;
 D=Normal(Flat(P-Location));
 if(VSize(D)<0.1) D=vector(Rotation);
 S=D cross vect(0,0,1);
 for(I=0;I<2;I++)
 {
  if(I==1) S=-S;
  Pt=Location+S*105+D*60;
  if(PointReachable(Pt) && SafeLanding(Pt)
       && VSize(Pt-Lead.Location)<480)
  {
   SideStep=Pt;
   return true;
  }
 }
 return false;
}

function bool ValidEnemy(Pawn Q)
{
 if(Q==None || ScriptedPawn(Q)==None || Q.Health<=0 || Q.bDeleteMe
      || Q.bHidden || !Q.bProjTarget) return false;
 if(Q.Enemy!=Lead && Q.Enemy!=self) return false;
 if(Q.IsA('Nali') || Q.IsA('Cow') || Q.IsA('Bird1') || Q.IsA('NaliRabbit')
      || Q.IsInState('Mutilating') || Q.IsInState('TriggerAlarm')
      || Q.IsInState('AlarmPaused')) return false;
 return true;
}

function ScanThreat()
{
 local Pawn Q,Best;
 local vector A,H,N;
 local float Score,D,Cost;
 A=Location+vect(0,0,1)*BaseEyeHeight;
 Score=1900;
 for(Q=Level.PawnList;Q!=None;Q=Q.NextPawn)
 {
  if(!ValidEnemy(Q)) continue;
  D=VSize(Q.Location-A);
  if(D>1700) continue;
  Cost=D;
  if(Q.Enemy==Lead) Cost-=160;
  if(Q==Threat) Cost-=100;
  if(Cost>=Score || Trace(H,N,Q.Location,A,true)!=Q) continue;
  Best=Q;
  Score=Cost;
 }
 Threat=Best;
}

// The scout keeps his own weapon; player pickups and ammo are untouched.
// Use the available campaign weapon models/sounds; controlled direct hits
// avoid splash damage and simplify friendly-fire prevention.
function ChooseWeapon(float Dist)
{
 local class<Weapon> K;
 local Weapon W;
 if(Level.TimeSeconds<NextWeapon && Weapon!=None) return;
 K=class'AutoMag';
 if(Dist<600 && Lead.FindInventoryType(class'Stinger')!=None) K=class'Stinger';
 else if(Dist>=900 && Lead.FindInventoryType(class'Rifle')!=None) K=class'Rifle';
 else if(Dist>=500 && Lead.FindInventoryType(class'ASMD')!=None) K=class'ASMD';
 if(Weapon==None || Weapon.Class!=K)
 {
  W=Spawn(K,self);
  if(W!=None)
  {
   W.SetCollision(false,false,false);
   W.bHidden=True;
   W.SetPhysics(PHYS_None);
   W.GotoState('');
   if(Weapon!=None) Weapon.Destroy();
   Weapon=W;
   if(PlayerPawn(Lead)!=None && Level.TimeSeconds-LastMessage>14)
   {
    PlayerPawn(Lead).ClientMessage("Malcom: Switching weapons. Cover me.");
    LastMessage=Level.TimeSeconds;
   }
  }
 }
 NextWeapon=Level.TimeSeconds+1.2;
 FireInterval=0.46;
 ShotDamage=12;
 AttackRange=1150;
 if(Weapon!=None && Weapon.IsA('Stinger'))
 {
  FireInterval=0.33; ShotDamage=13; AttackRange=1050;
 }
 else if(Weapon!=None && Weapon.IsA('ASMD'))
 {
  FireInterval=0.82; ShotDamage=26; AttackRange=1650;
 }
 else if(Weapon!=None && Weapon.IsA('Rifle'))
 {
  FireInterval=1.0; ShotDamage=32; AttackRange=1700;
 }
}

function Defend()
{
 local vector A,B,H,N;
 local float Dist;
 if(Level.TimeSeconds-LastScan>=0.38 || !ValidEnemy(Threat))
 {
  LastScan=Level.TimeSeconds;
  ScanThreat();
 }
 if(!ValidEnemy(Threat) || VSize(Lead.Location-Location)>1500) return;
 A=Location+vect(0,0,1)*BaseEyeHeight;
 B=Threat.Location-A;
 Dist=VSize(B);
 ChooseWeapon(Dist);
 if(Dist>AttackRange || Level.TimeSeconds-LastShot<FireInterval) return;
 if(Trace(H,N,Threat.Location,A,true)!=Threat) return;
 if(VSize(Lead.Location-Location)<520)
 {
  DesiredRotation=rotator(B);
  ViewRotation=DesiredRotation;
 }
 if((vector(Rotation) dot Normal(B))<0.66) return;
 if(VSize(Velocity)<25) PlayAnim('StillSmFr',1,0.05);
 else if(Physics==PHYS_Walking) PlayAnim('RunSmFr',1,0.05);
 LastShot=Level.TimeSeconds;
 if(Weapon!=None) PlaySound(Weapon.FireSound,SLOT_Interact,0.8);
 else PlaySound(class'AutoMag'.Default.FireSound,SLOT_Interact,0.8);
 // Recheck the exact line of fire: any intervening actor blocks the shot.
 if(Trace(H,N,Threat.Location,A,true)==Threat)
  Threat.TakeDamage(ShotDamage,Lead,H,Normal(B)*800,'shot');
}

function Timer()
{
 local float Gap,Shift;
 if(Lead==None || Lead.bDeleteMe || Lead.Health<=0 || Team==None)
 { Destroy(); return; }
 Team.Remember();
 ObserveLeader();
 Gap=VSize(Lead.Location-Location);
 Shift=VSize(Location-Previous);
 if(Physics==PHYS_Falling)
 {
  DoAnim('JumpSmFr');
  Stuck=0;
 }
 else
 {
  if(PlannedJump) PlannedJump=False;
  if(Gap>240 && Mover(Base)==None && Mover(Lead.Base)==None)
  {
   if(Shift<10) Stuck++; else Stuck=0;
   if(Stuck>5) MoveTimer=-1;
   if(Stuck>=75 && Team.Rejoin())
   {
    Stuck=0;
    JumpReady=False;
    MoveTimer=-1;
   }
  }
  else Stuck=0;
  if(Physics==PHYS_Swimming) DoAnim('SwimSm');
  else if(VSize(Velocity)>25) DoAnim('RunSm');
  else DoAnim('Breath1');
 }
 Previous=Location;
 Defend();
}

auto state Escort
{
 ignores SeePlayer,HearNoise;

 function HitWall(vector HitNormal, actor Wall)
 {
  if(Physics!=PHYS_Walking) return;
  MoveTimer=-1;
  // Let the engine's own path-adjustment code handle steps and walls;
  // try a tested forward landing first if the obstacle is low enough.
  if(Lead!=None && Stuck>=2)
  {
   if(TryJump(Location+Normal(Flat(Lead.Location-Location))*225))
    return;
   HasStep=ChooseStep(Lead.Location);
   if(!HasStep && PickWallAdjust() && Physics==PHYS_Walking)
   {
    SideStep=Destination;
    HasStep=PointReachable(SideStep);
   }
  }
 }

Begin:
 Sleep(0.09);
 if(Lead==None || Lead.Health<=0) { Destroy(); Stop; }
 if(Physics==PHYS_Falling) { Sleep(0.15); Goto('Begin'); }
 // On the same moving platform, ride rather than run off its edge.
 if(Mover(Base)!=None && Base==Lead.Base)
 {
  Acceleration=vect(0,0,0);
  Sleep(0.25);
  Goto('Begin');
 }
 // Follow closely rather than crowding the player.  Dodge and strafe
 // while defending if a safe point nearby can be reached.
 if(VSize(Location-Lead.Location)<170 && Abs(Location.Z-Lead.Location.Z)<74
      && Mover(Lead.Base)==None && FastTrace(Lead.Location,Location))
 {
  Acceleration=vect(0,0,0);
  if(ValidEnemy(Threat) && Physics==PHYS_Walking && Level.TimeSeconds>NextDodge)
  {
   NextDodge=Level.TimeSeconds+1.0;
   if(ChooseStep(Threat.Location)) StrafeFacing(SideStep,Threat);
  }
  Sleep(0.12);
  Goto('Begin');
 }
 if(JumpReady && VSize(Flat(Location-TakeoffPoint))<100
     && Abs(Location.Z-TakeoffPoint.Z)<80
     && VSize(Location-Lead.Location)>180
     && !ActorReachable(Lead))
 {
  if(TryJump(LandingPoint))
  {
   JumpReady=False;
   Sleep(0.25);
   Goto('Begin');
  }
 }
 if(HasStep)
 {
  HasStep=False;
  if(PointReachable(SideStep)) MoveTo(SideStep,1.0);
  Goto('Begin');
 }
 if(ActorReachable(Lead))
 {
  FollowPoint=Lead.Location+Normal(Flat(Location-Lead.Location))*112;
  if(Mover(Lead.Base)!=None)
   FollowPoint=Lead.Location+Normal(Flat(Location-Lead.Location))*52;
  if(ValidEnemy(Threat) && VSize(Lead.Location-Location)<525
       && PointReachable(FollowPoint))
   StrafeFacing(FollowPoint,Threat);
  else MoveTo(FollowPoint,1.0);
  Goto('Begin');
 }
 // Use stock 227i routes including lift exits/centres and doors.
 Goal=FindPathToward(Lead);
 if(SpecialPause>0)
 {
  Sleep(FMin(SpecialPause,1.0));
  SpecialPause=0;
  Goto('Begin');
 }
 if(Goal!=None)
 {
  MoveToward(Goal,1.0);
  Goto('Begin');
 }
 if(JumpReady && PointReachable(TakeoffPoint)
      && VSize(Location-TakeoffPoint)>80)
 {
  MoveTo(TakeoffPoint,1.0);
  Goto('Begin');
 }
 if(Team!=None && Team.Waypoint(Detour))
 {
  MoveTo(Detour,1.0);
  Goto('Begin');
 }
 if(Stuck>=2 && TryJump(Location+Normal(Flat(Lead.Location-Location))*230))
 {
  Sleep(0.25);
  Goto('Begin');
 }
 if(ChooseStep(Lead.Location))
 {
  MoveTo(SideStep,1.0);
  Goto('Begin');
 }
 Sleep(0.24);
 Goto('Begin');
}
