"""Fixed NIST examples plus independent AES computations with synthetic keys."""
from pathlib import Path
import random
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes

key = '2b7e151628aed2a6abf7158809cf4f3c'
known = [
    ('000102030405060708090a0b0c0d0e0f','00112233445566778899aabbccddeeff','69c4e0d86a7b0430d8cdb78070b4c55a'),
    (key,'6bc1bee22e409f96e93d7e117393172a','3ad77bb40d7a3660a89ecaf32466ef97'),
    (key,'ae2d8a571e03ac9c9eb76fac45af8e51','f5d3d58503b9699de785895a96fdbaaf'),
    (key,'30c81c46a35ce411e5fbc1191a0a52ef','43b1cd7f598ece23881b00e3ed030688'),
    (key,'f69f2445df4f9b17ad2b417be66c3710','7b0c785e27e8ad3f8223207104725dd4'),
    ('0'*32,'0'*32,'66e94bd4ef8a2c3b884cfa59ca342b2e'),
]

def encrypt(k,p):
    # ECB exposes one raw block without an IV or padding in this test oracle.
    ctx = Cipher(algorithms.AES(bytes.fromhex(k)),modes.ECB()).encryptor()
    return (ctx.update(bytes.fromhex(p))+ctx.finalize()).hex()

rng=random.Random(1282026)
vectors=known.copy()
for i in range(128):
    bit=f'{1<<i:032x}'
    for k,p in [(bit,'0'*32),('0'*32,bit)]:
        vectors.append((k,p,encrypt(k,p)))
for _ in range(1024):
    k,p=rng.randbytes(16).hex(),rng.randbytes(16).hex()
    vectors.append((k,p,encrypt(k,p)))
with Path('build/vectors.hex').open('w') as f:
    for k,p,c in vectors:
        if encrypt(k,p)!=c:
            raise ValueError('known-answer mismatch')
        print(k+p+c,file=f)
