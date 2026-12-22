import wovenColor from './wovenColor.jpg';
import wovenNormalGL from './wovenNormalGL.jpg';
import wovenRoughness from './wovenRoughness.jpg';
import nylonColor from './nylonColor.jpg';
import nylonNormalGL from './nylonNormalGL.jpg';
import nylonRoughness from './nylonRoughness.jpg';
import leatherColor from './leatherColor.jpg';
import leatherNormalGL from './leatherNormalGL.jpg';
import leatherRoughness from './leatherRoughness.jpg';
import meshColor from './meshColor.jpg';
import meshNormalGL from './meshNormalGL.jpg';
import meshRoughness from './meshRoughness.jpg';

// Color, OpenGL normal, roughness, repeats per 12 cm, normal strength.
export default [
  [wovenColor, wovenNormalGL, wovenRoughness, 0.42, 0.72],
  [nylonColor, nylonNormalGL, nylonRoughness, 0.5, 0.5],
  [leatherColor, leatherNormalGL, leatherRoughness, 0.55, 0.72],
  [meshColor, meshNormalGL, meshRoughness, 2.5, 0.7],
];
