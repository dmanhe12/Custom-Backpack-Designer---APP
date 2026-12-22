## Active Laptop finish

midnightNormal.png and midnightRough.png derive from the supplied Meshy Midnight Commuter Backpack atlas, crop (94,1190) to (606,1702), with 32 px edge blending and enhanced contrast. No albedo or metallic map is used. Applied only to Main, Pouch, VerticalPouch, SideZip and SideZipL. The following older maps are excluded from the bundle.

# Laptop PBR maps

Adapted from ambientCG 1K JPG sets under [CC0](https://docs.ambientcg.com/license/).
The names describe the simulated finish in the viewer.

- Woven / Oxford-style cloth uses [Fabric070](https://ambientcg.com/view?id=Fabric070).
- Coated nylon uses [Fabric082A](https://ambientcg.com/view?id=Fabric082A).
- PU finish and leather details use [Leather001](https://ambientcg.com/view?id=Leather001).
- Ventilated back and shoulder padding use [Fabric010](https://ambientcg.com/view?id=Fabric010).

Color was desaturated and normalized for tinting. Roughness was remapped for each finish.
NormalGL retains the OpenGL convention. All maps are 512 square for mobile.
Run node build.mjs from tools/laptop to embed the maps in the offline viewer.

PU only uses the user-supplied puGrain.png as a height source. viewer.js derives neutral normal and roughness maps at startup. No source color is applied.
