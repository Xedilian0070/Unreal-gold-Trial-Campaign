class MalcomRules extends TrailRules;

var bool Introduce;

function Lost()
{
 Guard=None;
 Retry=Level.TimeSeconds+6;
 if(PlayerPawn(Leader)!=None)
  PlayerPawn(Leader).ClientMessage("Malcom is down. He'll regroup from the level entrance in six seconds.");
}

function bool Rejoin()
{
 if(Leader==None || Mover(Leader.Base)!=None || Leader.Region.Zone.bKillZone)
  return false;
 return Super.Rejoin();
}

function bool Deploy(vector Center,bool BringBack)
{
 local vector V,H,N;
 local int J;
 local rotator R;
 local Actor Floor;
 local PointRegion PR;
 for(J=0;J<17;J++)
 {
  R.Yaw=J*8192;
  V=Center+vector(R)*(96+48*(J/8));
  if(J==16) V=Center;
  if(!FastTrace(V,Center)) continue;
  Floor=Trace(H,N,V-vect(0,0,125),V,false);
  if(Floor==None || N.Z<0.65) continue;
  V=H+vect(0,0,41);
  if(VSize(V-Leader.Location)<58) continue;
  PR=Level.GetLocZone(V);
  if(PR.Zone==None || PR.Zone.bPainZone || PR.Zone.bKillZone) continue;
  if(BringBack)
  {
   if(Guard!=None && Guard.SetLocation(V))
   {
    Guard.SetMovementPhysics();
    Guard.Velocity=vect(0,0,0);
    if(PlayerPawn(Leader)!=None)
     PlayerPawn(Leader).ClientMessage("Malcom: Found you. Let's keep moving.");
    return true;
   }
  }
  else
  {
   Guard=Spawn(class'MalcomScout',,,V,Leader.Rotation);
   if(Guard!=None)
   {
    Guard.Start(Leader,Self);
    if(PlayerPawn(Leader)!=None)
    {
     if(!HasDeployed && Introduce)
      PlayerPawn(Leader).ClientMessage("Malcom: Hey, looks like it's just us now. Keep your gun ready. Let's find the others and get off this rock together. I've got your back.");
     else if(!HasDeployed)
      PlayerPawn(Leader).ClientMessage("Malcom: Right behind you. Lead the way.");
     else
      PlayerPawn(Leader).ClientMessage("Malcom: I'm back. Hold on, I'm coming to you.");
    }
    HasDeployed=True;
    Log("Malcom: deployed at"@Guard.Location);
    return true;
   }
  }
 }
 return false;
}
