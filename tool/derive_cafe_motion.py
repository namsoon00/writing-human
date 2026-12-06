"""Derive only the samples used by the cafe. Run with Python 3 and NumPy.

Source: ACCAD/The Ohio State University, Open Motion Project, Male 1 BVH.
https://accad.osu.edu/research/motion-lab/mocap-system-and-data
CC BY 3.0 https://creativecommons.org/licenses/by/3.0/
Usage: python3 tool/derive_cafe_motion.py /path/to/Male1_bvh.zip
"""

import io
import re
import sys
import zipfile

import numpy as np

def load(archive, clip):
    head, motion = archive.read(clip).decode('ascii').split('MOTION')
    tokens = iter(re.findall(r'[{}]|[^\s{}]+', head))
    assert next(tokens) == 'HIERARCHY'
    joints = {}
    index = 0
    def read_joint(kind, parent):
        nonlocal index
        name = next(tokens)
        if kind == 'End':
            name = parent + 'End'
        assert next(tokens) == '{'
        assert next(tokens) == 'OFFSET'
        offset = np.array([float(next(tokens)) for _ in range(3)])
        token = next(tokens)
        channels = []
        if token == 'CHANNELS':
            n = int(next(tokens))
            channels = [(next(tokens), i) for i in range(index, index + n)]
            index += n
            token = next(tokens)
        joints[name] = (parent, offset, channels)
        while token != '}':
            read_joint(token, name)
            token = next(tokens)
    read_joint(next(tokens), None)
    lines = motion.strip().splitlines()
    values = np.loadtxt(io.StringIO('\n'.join(lines[2:])))
    angles = np.deg2rad(values)
    p = {}
    rot = {}
    n = len(values)
    for name, (parent, offset, channels) in joints.items():
        positions = np.broadcast_to(offset, (n, 3)).copy()
        matrices = np.broadcast_to(np.eye(3), (n, 3, 3)).copy()
        for channel, i in channels:
            axis = 'XYZ'.index(channel[0])
            if channel.endswith('position'):
                positions[:, axis] = values[:, i]
                continue
            a, b = (axis + 1) % 3, (axis + 2) % 3
            m = np.broadcast_to(np.eye(3), (n, 3, 3)).copy()
            c, s = np.cos(angles[:, i]), np.sin(angles[:, i])
            m[:, a, a] = m[:, b, b] = c
            m[:, a, b], m[:, b, a] = -s, s
            matrices = matrices @ m
        if parent is None:
            p[name] = positions
            rot[name] = matrices
        else:
            p[name] = p[parent] + np.einsum('nij,nj->ni', rot[parent], positions)
            rot[name] = rot[parent] @ matrices
    return p


def axes(p, span):
    spread = p['Hips'][span[1]] - p['Hips'][span[0]]
    spread[1] = 0
    front = spread / np.linalg.norm(spread)
    right = np.cross(front, [0, 1, 0])
    return front, right


def resample(values, times):
    return np.interp(times, np.arange(len(values)), values)


def normalized_ramp(hips, first, last, reverse=False):
    """Keep measured acceleration shape and join at half the ramp distance."""
    direction, _ = axes({'Hips': hips}, (first, last))
    speeds = np.gradient(hips, axis=0) @ direction
    speed = resample(speeds, np.linspace(first, last, 13))
    if reverse:
        speed = speed[::-1]
    speed = np.maximum.accumulate(speed)
    speed = (speed - speed[0]) / (speed[-1] - speed[0])
    return (speed + 1 - speed[::-1]) / 2


def walk_samples(points):
    # These heel strikes and toe-offs were located in the steady part of B3.
    right_cycles = [(65, 85, 99), (99, 119, 133), (133, 154, 167)]
    left_cycles = [(82, 102, 116), (116, 136, 150)]
    front, right = axes(points, (65, 166))
    phase = np.arange(24) / 24
    hips = points['Hips']
    across = points['RightUpLeg'] - points['LeftUpLeg']
    yaw = np.arctan2(across @ front, across @ right)
    shoulders = points['RightArm'] - points['LeftArm']
    chest = points['Neck'] - points['Spine']
    head = points['HeadEnd'] - points['Head']
    shoulder_heading = np.arctan2(shoulders @ front, shoulders @ right)
    upper = [
        np.unwrap(shoulder_heading - yaw),
        np.arctan2(shoulders[:, 1], shoulders @ right),
        np.arctan2(-chest @ front, chest[:, 1]),
        np.arctan2(-head @ right, head[:, 1]),
        np.arctan2(-head @ front, head[:, 1]),
    ]
    columns = []
    upper_cycles = []
    for first, _, last in right_cycles:
        t = first + phase * (last - first)
        hip_x = resample(hips @ right, t)
        hip_x -= (hips[first] @ right) + phase * ((hips[last] - hips[first]) @ right)
        hip_y = resample(hips[:, 1], t)
        pelvis = resample(yaw, t)
        row = [hip_x - hip_x.mean(), hip_y - hip_y.mean(), pelvis - pelvis.mean()]
        for side in ('Left', 'Right'):
            wrist = (points[side + 'Hand'] - points[side + 'Arm']) @ front
            wrist = resample(wrist, t)
            row.append(wrist - wrist.mean())
        columns.append(row)
        angles = np.array([resample(channel, t) for channel in upper])
        upper_cycles.append(angles - angles.mean(axis=1, keepdims=True))
    sway, bob, pelvis, left_arm, right_arm = np.mean(columns, axis=0)
    body = np.array([
        (sway * .0037).clip(-.016, .016),
        (bob * .003).clip(-.012, .012) - .007,
        (pelvis * .65).clip(-.095, .095),
        (-left_arm * .0033).clip(-.066, .066),
        (-right_arm * .0033).clip(-.066, .066),
    ]).T
    left = foot_samples(points, front, 'Left', left_cycles)
    right = foot_samples(points, front, 'Right', right_cycles)
    return body, left, right, np.mean(upper_cycles, axis=0).T


def foot_samples(points, front, side, cycles):
    """Keep left and right stance timing and swing paths distinct."""
    phase = np.arange(32) / 32
    swing_phase = np.linspace(0, 1, 33)
    ankle = points[side + 'Foot']
    toe = points[side + 'ToeBase'] - ankle
    angle = np.arctan2(toe[:, 1], toe @ front)
    advance = ankle @ front
    stance = np.mean([(release-first)/(last-first) for first, release, last in cycles])
    feet, progression = [], []
    for first, release, last in cycles:
        times = np.interp(phase, [0, stance, 1], [first, release, last])
        swing = ((phase - stance) / (1 - stance)).clip(0, 1)
        baseline = ankle[release, 1] + swing * (ankle[last, 1] - ankle[release, 1])
        lift = (resample(ankle[:, 1], times) - baseline).clip(0)
        pitch = resample(angle, times) - resample(angle, (first + release) / 2)
        feet.append([lift, pitch])
        travel = resample(advance, release + swing_phase * (last - release))
        progression.append((travel - travel[0]) / (travel[-1] - travel[0]))
    lift, pitch = np.mean(feet, axis=0)
    # Short limbs need a shallower foot arc; taper the swing at both contacts.
    lift = .033 * np.tanh(lift * .0034 / .033)
    limit = np.where(pitch < 0, .21, .13)
    pitch = limit * np.tanh(pitch * .31 / limit)

    def smooth(values):
        clipped = values.clip(0, 1)
        return clipped * clipped * (3 - 2 * clipped)

    # Use the measured acceleration shape and compress its peaks to fit the
    # existing stride length. A soft start and finish keep the support foot still.
    speed = np.gradient(np.mean(progression, axis=0), swing_phase).clip(0) ** .55
    speed *= smooth(swing_phase / .10) * smooth((1 - swing_phase) / .10)
    distance = np.r_[0, np.cumsum((speed[1:] + speed[:-1]) / 2)]
    return stance, np.column_stack((lift, pitch)), distance / distance[-1]


def turn_profile(points, first, last):
    """Measure shoulder lead and sway while the hips follow a turn."""
    pelvis = points['RightUpLeg'] - points['LeftUpLeg']
    shoulders = points['RightArm'] - points['LeftArm']
    heading = np.unwrap(np.arctan2(pelvis[:, 2], pelvis[:, 0]))
    shoulder = np.unwrap(np.arctan2(shoulders[:, 2], shoulders[:, 0]))
    difference = (shoulder - heading + np.pi) % (2 * np.pi) - np.pi
    lead = difference - np.median(difference[first-12:first])
    root = points['Hips']
    leg_midpoint = (points['RightFoot'] + points['LeftFoot']) / 2
    right = np.column_stack((np.cos(heading), np.zeros(len(heading)), np.sin(heading)))
    sway = np.einsum('ij,ij->i', root - leg_midpoint, right)
    sway -= np.median(sway[first-12:first])
    sample_times = np.linspace(first, last, 13)
    taper = np.sin(np.linspace(0, np.pi, 13)) ** 2
    return list(zip(
        (resample(lead, sample_times) * .58).clip(-.13, .13) * taper,
        (resample(sway, sample_times) * .0025).clip(-.026, .026) * taper,
    ))


def rows(name, values):
    def number(value):
        rounded = round(float(value), 5)
        return str(rounded or 0.0)
    print(f'const {name} = <List<double>>[')
    for row in values:
        print('  [' + ', '.join(map(number, row)) + '],')
    print('];\n')


if __name__ == '__main__':
    with zipfile.ZipFile(sys.argv[1]) as archive:
        def points(sequence):
            clip = next(n for n in archive.namelist() if n.startswith(f'Male1_B{sequence}_'))
            return load(archive, clip)

        print('// Generated by tool/derive_cafe_motion.py. See docs/cafe-motion-credits.md.\n')
        print("part of 'cafe_recorded_motion.dart';\n")
        body, left, right, upper = walk_samples(points(3))
        rows('_walkSamples', body)
        rows('_upperBodySamples', upper)
        rows('_footContactSamples', [(left[0], right[0])])
        rows('_leftFootSamples', left[1])
        rows('_rightFootSamples', right[1])
        rows('_footSwingSamples', zip(left[2], right[2]))
        rows('_speedSamples', zip(
            normalized_ramp(points(1)['Hips'], 75, 127),
            normalized_ramp(points(2)['Hips'], 146, 182, reverse=True),
        ))
        rows('_leftTurnSamples', turn_profile(points(9), 151, 194))
        rows('_rightTurnSamples', turn_profile(points(12), 125, 168))
