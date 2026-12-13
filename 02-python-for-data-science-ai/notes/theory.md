# Course 2 — Python for Data Science & AI: theory review

## 1. Python basics
- **Types**: `int`, `float`, `str`, `bool`, `None`. Check with `type(x)`; convert with `int()`, `float()`, `str()`.
- Python is **dynamically typed** (type belongs to the value, not the variable) and **interpreted**.
- **Strings** are immutable sequences: indexing, slicing, methods (`upper`, `replace`, `split`, `find`).

## 2. Data structures
| Structure | Syntax | Ordered | Mutable | Duplicates | Use for |
|---|---|---|---|---|---|
| list | `[1, 2]` | yes | yes | yes | sequence you change |
| tuple | `(1, 2)` | yes | no | yes | fixed records, dict keys |
| set | `{1, 2}` | no | yes | no | uniqueness, membership tests |
| dict | `{"a": 1}` | insertion order | yes | keys unique | lookup by key |

- **Aliasing vs copying**: `b = a` points to the same list; `b = a.copy()` or `a[:]` makes a new one.

## 3. Control flow
- `if / elif / else`, comparison and logical operators (`and`, `or`, `not`).
- Loops: `for` over any iterable, `while` until a condition is false; `range()`, `enumerate()`, `zip()`.
- `break` exits the loop, `continue` skips to the next iteration.

## 4. Functions
- Defined with `def`; parameters can have defaults; return with `return` (otherwise `None`).
- **Scope**: local variables live inside the function; global ones outside. Avoid changing globals.
- `*args` (extra positional), `**kwargs` (extra keyword arguments).
- `lambda` = small anonymous function, often with `map`, `filter`, `sorted(key=...)`.

## 5. Exceptions
- `try / except / else / finally`. Catch specific exceptions (`ValueError`, `ZeroDivisionError`, `FileNotFoundError`), not bare `except:`.
- `raise` to signal an error yourself.

## 6. Object-oriented programming
- **Class** = blueprint; **object** = instance. `__init__` sets attributes; methods take `self`.
- `dir(obj)` lists attributes/methods.

## 7. Files
- Open with a context manager: `with open(path, mode) as f:` closes the file automatically.
- Modes: `r` read, `w` write (overwrites), `a` append, `b` binary.

## 8. pandas and NumPy
- **NumPy `ndarray`**: fixed-type, fast vectorised maths; broadcasting.
- **pandas**: `Series` (1-D labelled) and `DataFrame` (table). Read files, select (`loc` by label, `iloc` by position), filter, group, merge, handle missing values.

## 9. APIs and web data
- **API** = contract for programs to talk. **REST** API over HTTP: methods `GET`, `POST`, `PUT`, `DELETE`; data usually JSON.
- Status codes: `200` OK, `201` created, `400` bad request, `401/403` auth, `404` not found, `500` server error.
- `requests` library to call APIs. **Web scraping**: download HTML, parse with **BeautifulSoup**; respect robots.txt and terms.
- Formats: CSV, JSON, XML, Excel — pandas reads all of them.

## Interview questions
1. **List vs tuple?** List is mutable, tuple immutable (can be a dict key, safer for fixed data).
2. **`loc` vs `iloc`?** `loc` uses labels, `iloc` integer positions.
3. **Why use `with open(...)`?** Closes the file even if an error happens.
4. **How do you handle missing values in pandas?** Find with `isna()`, then `dropna()` or `fillna()` depending on meaning.
5. **What is a REST API?** HTTP-based interface using standard methods on resources, usually exchanging JSON.
