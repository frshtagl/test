"""Deterministic 44-triangle bevel block for the Scout's shoulder and sole."""
from itertools import product
from math import atan2, sqrt
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "godot/assets/robots/scout_chamfer.obj"


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(v):
    length = sqrt(dot(v, v))
    return tuple(x / length for x in v)


def build():
    vertices = [
        tuple(sign[i] * (0.5 if i == axis else 0.38) for i in range(3))
        for sign in product((-1, 1), repeat=3)
        for axis in range(3)
    ]
    directions = sorted(v for v in product((-1, 0, 1), repeat=3) if any(v))
    obj = ["# Original Arena Zero machined armour block", "o ScoutChamfer", "s off"]
    obj += ["v %.6f %.6f %.6f" % v for v in vertices]
    obj += ["vn %.6f %.6f %.6f" % unit(d) for d in directions]
    faces = []
    for normal_id, d in enumerate(directions, 1):
        plane = max(dot(d, v) for v in vertices)
        on_face = [i for i, v in enumerate(vertices) if abs(dot(d, v) - plane) < 1e-8]
        tangent = unit(cross(d, (0, 0, 1) if d[:2] != (0, 0) else (0, 1, 0)))
        bitangent = cross(unit(d), tangent)
        center = tuple(sum(vertices[i][j] for i in on_face) / len(on_face) for j in range(3))
        def angle(i):
            offset = tuple(v - c for v, c in zip(vertices[i], center))
            return atan2(dot(offset, bitangent), dot(offset, tangent))
        on_face.sort(key=angle)
        assert len(on_face) in (3, 4)
        for j in range(1, len(on_face) - 1):
            tri = (on_face[0], on_face[j], on_face[j + 1])
            a, b, c = (vertices[i] for i in tri)
            assert dot(d, cross(tuple(y - x for x, y in zip(a, b)), tuple(y - x for x, y in zip(a, c)))) > 0
            faces.append(tri)
            obj.append("f " + " ".join(f"{i + 1}//{normal_id}" for i in tri))
    edges = {}
    for tri in faces:
        for a, b in zip(tri, tri[1:] + tri[:1]):
            key = tuple(sorted((a, b)))
            edges[key] = edges.get(key, 0) + 1
    assert len(vertices) == 24 and len(faces) == 44 and set(edges.values()) == {2}
    return "\n".join(obj) + "\n"


if __name__ == "__main__":
    OUT.write_text(build(), encoding="ascii", newline="\n")
