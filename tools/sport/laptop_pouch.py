"""Copy the Laptop GLB's right pouch into the Sport preview mesh."""
import json
import math
import struct
from pathlib import Path


def add_laptop_pouch(ranges, vertices, triangles):
    glb = (Path(__file__).parents[1] / 'laptop/laptop.glb').read_bytes()
    end = 20 + struct.unpack_from('<I', glb, 12)[0]
    scene = json.loads(glb[20:end])
    nodes = scene['nodes']

    # Blender exports this model as uncompressed float vectors and uint16 indices.
    def read(index, fmt):
        acc = scene['accessors'][index]
        view = scene['bufferViews'][acc['bufferView']]
        start = end + 8 + view.get('byteOffset', 0) + acc.get('byteOffset', 0)
        stride = view.get('byteStride', struct.calcsize(fmt))
        return [struct.unpack_from(fmt, glb, start + i * stride)
                for i in range(acc['count'])]

    # Flutter sorts triangles by center depth. Split long faces along the
    # sleeve and trim so they don't hide the zipper at oblique angles.
    midpoints = {}

    def triangle(a, b, c):
        def length(i, j):
            return math.dist(vertices[i][:3], vertices[j][:3])

        a, b, c = max(((a, b, c), (b, c, a), (c, a, b)),
                      key=lambda edge: length(*edge[:2]))
        if length(a, b) <= .032:
            triangles.append((a, b, c))
            return
        edge = min(a, b), max(a, b)
        if edge not in midpoints:
            midpoints[edge] = len(vertices)
            vertices.append(tuple((x + y) / 2 for x, y in zip(vertices[a], vertices[b])))
        mid = midpoints[edge]
        triangle(a, mid, c)
        triangle(mid, b, c)

    def append(node, origin):
        if 'scale' in node or 'rotation' in node:
            raise ValueError('Unexpected Laptop pouch transform: ' + node['name'])
        offset = [a + b for a, b in zip(origin, node.get('translation', (0, 0, 0)))]
        for child in node.get('children', []):
            append(nodes[child], offset)
        if 'mesh' not in node:
            return
        name = 'Pouch_' + node['name'].split('.')[0]
        start = len(vertices)
        for primitive in scene['meshes'][node['mesh']]['primitives']:
            attrs = primitive['attributes']
            base = len(vertices)
            positions = read(attrs['POSITION'], '<3f')
            normals = read(attrs['NORMAL'], '<3f')
            for point, (nx, ny, nz) in zip(positions, normals):
                # PouchR local axes: width, height, outward. Fit inside Sport's side panel.
                w, h, depth = [(p + t) * .018 for p, t in zip(point, offset)]
                vertices.append((.234 + depth, -.125 + w, -.236 + h, nz, nx, ny))
            idx = primitive['indices']
            fmt = {5123: '<H', 5125: '<I'}[scene['accessors'][idx]['componentType']]
            indices = [base + i for i, in read(idx, fmt)]
            for i in range(0, len(indices), 3):
                triangle(*indices[i:i + 3])
        ranges[name] = [start, len(vertices) - start]

    append(next(n for n in nodes if n['name'] == 'PouchR'), (0, 0, 0))
