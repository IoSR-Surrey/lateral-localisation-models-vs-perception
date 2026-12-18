# Simon2010

>L. S. R. Simon and R. Mason, 'Time and level localisation curves for a regularly-spaced octagon loudspeaker array', 
in *Proc. of the 128th AES Convention*, London, UK, 2010. <https://aes.org/publications/elibrary-page/?id=15376>

## Files required by the loader

| File | Notes |
| --- | --- |
| `original data/resultsmain.xls` | Raw per-participant results (70 sheets); from authors |
| `simon2010_trials.mat` | Generated from the xls by `convert_simon2010_xls_to_mat.m` |
| `original data/noise.wav` | Original experiment noise burst; tracked in this repo for stimulus generation |

`load_listexp_data('simon2010')` reads only the `.mat` file.
`generate_stimuli('simon2010', ...)` reads `noise.wav`.

Fit/plot analysis can restrict perceptual responses to a material subset via
`opts.simon2010_materials` (allowed: `noise`, `voice`, `cello`, `percu`).
The entry scripts default to `{'noise'}`. Model simulation still uses the
tracked `noise.wav` on the full condition set; the material filter is a
fit/plot view only.

## How to obtain

The perceptual results are **not publicly available**. They are available from the
authors on request. Once you have `resultsmain.xls`, place it in
`aux_data/Simon2010/original data/` and run once from MATLAB:

```matlab
convert_simon2010_xls_to_mat
```

The stimulus file `noise.wav` is included in the repository.
