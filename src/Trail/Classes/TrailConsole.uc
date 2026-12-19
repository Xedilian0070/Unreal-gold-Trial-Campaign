class TrailConsole extends UnrealConsole;
var float Poll;
var bool WithScout;
event Tick(float Dt)
{
 local PlayerPawn P;
 local GameRules G;
 local TrailRules R;
 Super.Tick(Dt);
 Poll-=Dt;
 if(Poll>0 || Viewport==None) return;
 Poll=0.8;
 P=Viewport.Actor;
 if(P==None || P.bDeleteMe || P.Health<=0 || P.Level.NetMode!=NM_Standalone || P.Level.Game==None) return;
 if(!P.Level.Game.IsA('SinglePlayer') && !P.Level.Game.IsA('VRikersGame')) return;
 for(G=P.Level.Game.GameRules;G!=None;G=G.NextRules)
  if(TrailRules(G)!=None) { R=TrailRules(G); break; }
 if(R==None) R=P.Spawn(class'TrailRules');
 if(R!=None) R.AttachToPlayer(P,WithScout);
}

defaultproperties
{
 WithScout=True
}
