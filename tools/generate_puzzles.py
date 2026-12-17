"""Generate an original bank of binary puzzles using forced deductions."""
from itertools import product
from pathlib import Path
import json
import random

rng = random.Random(783225)
bank = []
seen = set()

def legal(line, size):
    return max(line.count(1), line.count(2)) <= size // 2 and not any(
        a and a == b == c for a, b, c in zip(line, line[1:], line[2:])
    )

def solution(size):
    rows = [row for row in product((1, 2), repeat=size) if legal(row, size)]
    def extend(board):
        if len(board) == size:
            return sum((list(row) for row in board), [])
        for row in rng.sample(rows, len(rows)):
            partial = board + [row]
            if all(legal(c, size) for c in zip(*partial)):
                result = extend(partial)
                if result:
                    return result
        return None
    return extend([])

def deducible(givens, n, edges):
    board = givens.copy()
    while 0 in board:
        before = board.count(0)
        for i in range(n*n):
            if board[i]:
                continue
            options = []
            for v in (1, 2):
                board[i] = v
                row = i//n*n
                if legal(board[row:row+n], n) and legal(board[i%n::n], n) and all(
                    not board[a] or not board[b] or (board[a] == board[b]) == same
                    for a,b,same in edges
                ):
                    options.append(v)
            board[i] = options[0] if len(options) == 1 else 0
        if board.count(0) == before:
            return False
    return True

for index in range(30):
    n = 4 if index < 5 else 6
    while True:
        solved = solution(n)
        if tuple(solved) not in seen:
            break
    seen.add(tuple(solved))
    adjacent = [(i,j) for i in range(n*n) for j in (i+1,i+n)
                if j<n*n and (j==i+n or i//n==j//n)]
    edges = [(a,b,solved[a]==solved[b]) for a,b in rng.sample(adjacent,min(index//2,6))]
    givens = solved.copy()
    for i in rng.sample(range(n*n), n*n):
        givens[i] = 0
        if not deducible(givens,n,edges):
            givens[i] = solved[i]
        if givens.count(0) >= min(n*n-4, 4+index*2):
            break
    bank.append(dict(id=f'orbit-{index+1}',level=f'{index+1:02}', size=n,
                     difficulty=['Easy','Medium','Hard'][index//10],givens=givens,
                     solution=solved,relations=[dict(a=a,b=b,same=s) for a,b,s in edges]))
Path('assets/puzzles/puzzles.json').write_text(json.dumps(bank,indent=2)+'\n')
