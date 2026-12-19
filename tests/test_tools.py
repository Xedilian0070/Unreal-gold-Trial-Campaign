import base64, sys, tempfile, unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from common import ROOT, MAGIC, apply_recipe, build_ini, new_profile, recipe, resolve, sha

class RecipeTests(unittest.TestCase):
    def test_copy_and_small_metadata(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d); x=b"abcdefgh"; y=b"LOCAL-ASSET"
            (root/"stock.uax").write_bytes(y)
            expected=b"abcdXYLOCAL"
            row={"path":"Map.unr","before":sha(x),"after":sha(expected),"size":len(expected),
                 "sources":[{"path":"stock.uax","sha256":sha(y)}],
                 "operations":[["copy",0,4],["bytes",base64.b64encode(b"XY").decode()],["copy",0,5,1]]}
            self.assertEqual(apply_recipe(root,row,x),expected)
            with self.assertRaises(ValueError):apply_recipe(root,row,b"wrong")
            (root/"stock.uax").write_bytes(b"wrong")
            with self.assertRaises(ValueError):apply_recipe(root,row,x)
    def test_ammo_replacements(self):
        row={"path":"test.u","before":sha(b"abcd"),"after":sha(b"aZcd!"),
             "edits":[[1,90]],"append":"IQ=="}
        self.assertEqual(apply_recipe(Path("."),row,b"abcd"),b"aZcd!")
    def test_real_recipes_are_metadata_only(self):
        for name in ("maps","classic-sounds"):
            for row in recipe(name):
                self.assertEqual(len(row["before"]),64)
                self.assertEqual(len(row["after"]),64)
                for op in row["operations"]:
                    if op[0]=="bytes":
                        self.assertLess(len(base64.b64decode(op[1])),512)
        self.assertEqual(len(recipe("maps")),4)
        self.assertEqual(len(recipe("ammo500")),3)
    def test_compiled_mod_header(self):
        self.assertEqual((ROOT/"dist/Trail.u").read_bytes()[:4],MAGIC)

class ConfigTests(unittest.TestCase):
    def test_native_renderer_preserved(self):
        text="[Engine.Engine]\nGameRenderDevice=OpenGLDrv.OpenGLRenderDevice\nConsole=UMenu.UnrealConsole\n[SDLDrv.SDLClient]\nFullscreenViewportX=800\nFullscreenViewportY=600\n"
        output=new_profile(text,"malcom",True)
        self.assertIn("Console=TrailMalcom.MalcomConsole",output)
        self.assertIn("GameRenderDevice=OpenGLDrv.OpenGLRenderDevice",output)
        self.assertIn("FullscreenViewportY=1080",output)
        self.assertNotIn("D3D9Drv",output)
    def test_build_package_list(self):
        text="[Engine.EditorEngine]\nEditPackages=Core\nEditPackages=Trail\nEditPackages=UPak\n[Next]\n"
        out=build_ini(text,["Trail","TrailMalcom"])
        self.assertEqual(out.count("EditPackages=Trail\n"),1)
        self.assertIn("EditPackages=UPak\nEditPackages=Trail\nEditPackages=TrailMalcom\n[Next]",out)
    def test_case_insensitive_resolution(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d);(root/"system").mkdir();(root/"system"/"engine.u").write_bytes(b"x")
            self.assertEqual(resolve(root,"System/Engine.u").read_bytes(),b"x")
            with self.assertRaises(ValueError):resolve(root,"../escape",False)
if __name__=="__main__":unittest.main()
