class MalcomConsole extends UnrealConsole;
var float Poll;
var bool Introduced, Warned;

event Tick(float Dt)
{
 local PlayerPawn P;
 local GameRules G;
 local MalcomRules R;
 Super.Tick(Dt);
 Poll-=Dt;
 if(Poll>0 || Viewport==None) return;
 Poll=0.8;
 P=Viewport.Actor;
 if(P==None || P.bDeleteMe || P.Health<=0 || P.Level.NetMode!=NM_Standalone
      || P.Level.Game==None) return;
 if(!P.Level.Game.IsA('SinglePlayer') && !P.Level.Game.IsA('VRikersGame')) return;
 for(G=P.Level.Game.GameRules;G!=None;G=G.NextRules)
 {
  if(MalcomRules(G)!=None) { R=MalcomRules(G); break; }
  // Never duplicate the existing supply rules on an old Trail save.
  if(TrailRules(G)!=None)
  {
   if(!Warned)
   {
    P.ClientMessage("Malcom mode: this level uses the old Trail rules. Malcom joins on the next new level.");
    Warned=True;
   }
   return;
  }
 }
 if(R==None)
 {
  R=P.Spawn(class'MalcomRules');
  if(R!=None) R.Introduce=!Introduced;
 }
 if(R!=None)
 {
  R.AttachToPlayer(P,True);
  if(R.HasDeployed) Introduced=True;
 }
}
