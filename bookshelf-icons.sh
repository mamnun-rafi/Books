#!/usr/bin/env bash
# আইকনের ডেটা (build.yml এটি চালায়)
set -e
mkdir -p app/src/main/java/com/boighor/app
cat > app/src/main/java/com/boighor/app/Icons.java <<'BOOKSHELF_EOF'
package com.boighor.app;

final class Icons {
    static final String ROTATE =
            "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAAEu0lEQVR42u2cT6gVVRzHPzNzXqIVhZrYpnARRAvhkZEhggjiwqBF" +
            "URRRtGgRRYG0iZAWtokId4IgCob4L0FxUVEQ9F+CVIrkQX+pRQgFgenrvXtnWrzfgZ+HO2fm3jvn3Zm5c2C4b96d++6cz/x+39+f" +
            "OfOgHiOW17eBBaAHZBPc+sA88FZUAziRnNQq4DdgrexP8tzs91+Nqc8wQEq9RlonQBk1HIZmjDSwdcVKBycKKFIbShRHnkDTLSiS" +
            "iUVOZHInn3ksJwbOAx8F0KlYzmsXMKu+LzigRF77stmxBlgvkeoW4GfgcoFrxcDHwJ6AF/K25QIUKzAAdwDbgO3AA8AGYLU6/hqw" +
            "EfipwIVWybkaueJVelAPWBnaxawrWTBbgOfFdNfmWEZfJn6XAIoKLMmC6VV8UXs+tzUVWY2d8IPiCrvU+33RmFgJdKxEukeNh6lA" +
            "a/rAzcCbwMtKdK0/JyWiWisBWf/dCLwrr7aOSQrAMGSYbxwgo8LjMeBW2TceMNaqMqUrN9U9WTVjwHkUOKnE2XgENsuxqnng9zaV" +
            "GonA2QGcEP1Ic6wmc967DlwALgJzwF/AJeBHBbJxgHTESaRXc4+ynCwnf9E6dAk4BJwDfvFEwUa6WKZyGzvpY8Dtan9QXmGAP4A3" +
            "gCMqlEfOZ9KmirRtYq0D9skEzwKbgfsVhEGWY4DTwEvAn06vJx2Q9zQyzFuteQR4Sn73jLrqJkeMEwG62xH0WieDowCyZn9ZrCJV" +
            "mbBPc94BXlXHNBaMW1wOsgaAb4ErwIwHjhba7cDrAiujBSP2WFAi1fb5EnmKLRlmpeS42xPhWgFIi+cnJRM5607vSfJX6/BdRZi3" +
            "k/tUWZQPzgxwRkR9se7RqQoLshbzA/Cryprz8p7TwGOyH7Vdg7QOLQBf5pQDFs4p4HF5vzVwigAN0qFBcI4DTzhVOtMCyE72c5Xr" +
            "ZArOUeBJbryNw7QBiqTinpP9BYFzBHhaFa2tg1MGkC07+sDX8vMK4DDwbNvhlO0HWTfbB9wHfKHKiVbD0YCiEm72PfCQU+1XsUwl" +
            "KlnVu7ety4ysCkAJN979LPoiN4yPexJlop+9GKP0j8bK6I2CM6nmuQU+U6CDiSqay47euGmHAV4EXhDxnXTAWOO4my1vngMexr/Q" +
            "YZDVXQNeA94fx5KuMtn1gKG3zxzYgzT4gBy76LjyP0aZ4aTXBRa1X4bVHrdnno3qYpEy3bpW4KPcoq6kH1XU7mhSXZWEuMCmwNwb" +
            "3xEMAcg26OeAr6h/Z9CmCTuBO6uWCh+gD4FXGnSxPxBAebfCK3exlYRZ9hYi8qUFiWYwkQ617C0EoCzUH+9GB6gDtKxhvo0jr5dU" +
            "mKFPAyD9kJw7FlVAmjpAVj5mgW9yLCUScBvyKn7TcreCpWdCNg35malzsdSjNfopgKnUoGiM0iObJgsa9jMAcWdB/jFvWm45EfA3" +
            "S2sLoiGtZx442GZAtu3xHUurdbtM2jPHhBEbf9Mi0v0RxborVjtAHaDwAuaDZxqgU3FBKREM0HWa9SDKwnIBsm63FdhLPf9tjZsp" +
            "p8C9IWTDB2hWtiaWFsviYt29ebp7812YrwJQ2yEl4wLaD/xHO9c7/8vSoveRxft/+kaL4j2uugwAAAAASUVORK5CYII=";
    static final String ROTATE_BACK =
            "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAAEyklEQVR42u2cSYgcVRjHf7UMYYJidLyoeHA5CCoyEkgIeFACARdE" +
            "UFxBcvAgIl68KHgKKCGGXIIQFBIi4obEg6BBD4GIooIiIcEQF4SICCIER53MVFd56O+Dx6P2qjddVV0Pip4uav3V/1tf9UA3hi+f" +
            "+4A1IAKSGS4TYBXY63UAjicXtRn4FbhSvs/y2vT8Kz7dGSEQ060RdwlQQgdHSD9G7FhdvuEHnQHygECUELesiMwb6JOCEok+OgKB" +
            "FhvRoY5yfOAr4FMHfsqXa74HWDbO1yogjUJLwH3AOeB7YMXarg4wveDPgJccCuUyl4B8yRsOAo/Iut+Ar4ETwEngtOQ3aVGrDKjN" +
            "sn1oqbQNC4qARdcmpsrQBO8a4AFZAH4UMzkBfAH8YNyoV1JJun3UsnqiPLNtw/GpY35TgPtGNqo3cyPwOPA6cEpM8BBwa9fDZ9gC" +
            "nDVgAbjTyEA1oqWF6RC4RZYdBiRvaIDUfm8CDgPb05xcSphOBOom4PhQE0WFswt4G7hcvoclbX4TcAR4XpQ26aqJ+Q3gPAh8JHAm" +
            "JeGsizkeBXYb/mowPigQOHcD7xrRK6gA5y3gSdknpuPDr7jtBLjZgJOUPIbCeQd4QvaJu66eKoA0Mi0KnEtyHPLEuvFI4LwHPGaY" +
            "VefhVAGk6nlFFBRlmFVslBSJKCcEPgAeNdb3Ak5ZQBplbgeelb+DDOX4wH7gjMBYAD4EHu56OG8CSG/oZWN7LyV0B8ABCd1HZd37" +
            "wEOGM44Z2FClbDPKB7vBrfXXMSsy3mD5sDz/BnAp8IfVT1qXz1cdtGfM4x2yzqfnv1DWBz2ToYBYbvB34Ckj7AP8ZLVDejn8gic7" +
            "Mfo8pPgeDfMvAn9auY3fdzhFgBTGXcAWgeWlRKzTUsn7VskQ9x1OWSe9MyM0x4b9TvpQNrQNSNWwVZTjW6YVMp19PDbUCJUHSH3H" +
            "FcD1KZFIYXwHnDdKh7kCBHA104a2DUhN6dsGXYFBAFrKMZ8EOMvAR1HitUVgRSlwPODCvAJSEzoH/C1Zrq28f8QHDdZBm4C8DIWc" +
            "AW4DrjXW6ed54GdrXZ3hlShHzJZLlfMkbQAq6gn/Iouri0hKqDCh/px/owgbGnDCnCfnZ1x0G6alClwoyOoD2aaKgqKm1xhKIfo0" +
            "05mGWUfUJcvctNzZDdxbMVtPgH+BF4CPmyhphdm+D+h6OZlRaJdqd4SGDGf9XmBeXlanTWt3PpO6JuYZ0u3k9G+N6GW2Ypwliq5f" +
            "e2t7BC4ecFgg98HWWE0A6XzXWeDLHlTqmibsAq5q21XkAToOPNejh/2JACo7Fd7YxBZx89qbi8gXFySazpy0q9feXABKXB18HCOg" +
            "EdCGhvkhjqxeUmGGPg+AzB/J2WPdCEhzB0jdxzLwTYZSdHr9uqyKPxy4WcH0bbitFfeZOxOLc3yNVv3evPogr0HpkcyTgqruA+CP" +
            "Csofq+HAleMBfwGfU74FoupZBd4YMiBte5wC7h8z6fx7DKjZ+JsXJz2p6azHYnUENAJy78Dy4IU98FN+QSnhDNB/THvRUU8e9tpG" +
            "AVKzuwPYQzf/bY2dKcdMf1zcutvIA7QsSx9Liw0xsXFunnFufgzzbQAaOqSgKaDXgIsM8Jc6TN/lPtzEef8P9KiXazN3hlkAAAAA" +
            "SUVORK5CYII=";
    static final String PAGE_ICON =
            "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAADf0lEQVR42u2bv27UQBDGf3u+EBFIckgICkgVJVIKoKOlouA/ygPw" +
            "BFBAywtQIKDgDZDoCAUo1LQgUQAiApQGRAEUcEAO5S4+U3gszCkXnc/eXS+aT1r5rEje0bezM7NfdkChUCgUCoVCodgGJrDvFkFS" +
            "xUeiikmJ5JnUgKCGjFqsdAPo5953Abs9eVIC/Aa6O9jnlKBs8iZwETgHLAJ7PRL0C3gHPAYeAlvjkmQqImcBuA0clfeJirdvUcRA" +
            "T+x7CVwTwgqTZCogZx5YAfbJ92aANvDTI0HTwCzwQzzqG7AMrBclqSxBkbjxkvzeAu4CT4QkH8HaCDmngMuy9WNgDTgj5IxMUHNM" +
            "I5pCxrKQY+T9EvAUmKwig5TAF+A18Ay4J/YtAReABzn7rab5BLgOHAZawE3gPrA/l2IjT2NCttma/D4JdCRxrBQpRRpjunBfUvmi" +
            "PNvAqnhOT/6eeBx9sWNS7GqLnQvyjEcNL2W2wZTUOpGk1bZ8LxnibbbHdnM2gO+SMCKxd6poLLGNzNtsVdjZd7sjLLgZJ9jaJmce" +
            "ODRuJVsgo37KpfHKYJOgRALknDxtEzQHfJDsZEIgyEig/OjQg3oheVBm+LqQVIcYVDuCMpJ6juYhRIKMw1N9EiJBca4ws7nFohC3" +
            "WB/YAxy0fHA1wGdgI7QgHQFH5HQdW57nAPC86oVo4hY2YpFVScU2QTHwKrfFbBFkROKIQ6yDNoD3DrwzyCBNTqPRNL+D0S6kVyu1" +
            "lku5wzaCPGr4kDuiKj1W5Q6VO1TuULlD5Q6VO1TuGGZ4PCB32DyLZXJHUGl+UO4wFuexInf4vGAQBFxsMRdyBzm5I6gtlpc7XAXp" +
            "4BRFlTtU7qhG7tCjRk3kDr3doXJHObkjmDQ/KHfYRreOaT4ZkaS6yB2JS4I6pE0jMen12lng65Bs5aNnI7uN2yK9EhyLvR3bZ7Gs" +
            "Qu5KhdwlbT84DWxKQG7wVwfyMRpixybpjfuZAXtH3orjVriRrI4RA7rAceAF6eXtjMi+p9Ejvfp7Argh9hngjtgXjZo0TAn3zRro" +
            "8r0aMWmvxirp/WRfaMnCXcnZ9QY4y7+X3K2W59rtU4CkBeAWcIx69otdlfjjtF9skKSItOPwPGkPxzR+Ow7fAo9IOw5jPHUcDpKU" +
            "IetZ9YXKelarrjus/GehxKJFZZ1A++YVCoVCofhv8QcPR2N/pcd3wAAAAABJRU5ErkJggg==";
    static final String SCROLL_ICON =
            "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAAJR0lEQVR42u2cbYxcVRnHf/fOslv6YikoVlB8wRYJWnARQUorhVQb" +
            "CukHrbHUkABiTAwNVdFoiH5Qo2IUFA0fAFtLA6UIRS1CKpQaEOsKskXxBSm41oqUrlssfdvdmfHDPA/77+HemTsvOzvL7Elu5r6c" +
            "e855/ud5P+cOTJSJMlEmykRp2RI1sZ9Y+isCBftt+5Ir8yxudw6KjEtmAOcAJwKHgG3AowJSoR05x7njKuDfBpQeW4G5GbjsNQ3O" +
            "DxKA0WMQ+HC7geSELjUQDtnvU8D3gdXASwLSLuD1Jo5ROwDkhD4G5A2EtUCn1DkJ6AOG7PkX7H5Hu4jWCcBBI/6/pqQxkLrs/BIx" +
            "972BG/CaB6hbROjxwGK6TzQD6BeQzmhFXTRafsiAKWCAtxgYRTH7kdXZKNcXN9l5bTiQccbZdQ7pFS76uN3vEC6JgIVSpw84cjyD" +
            "lLU4CNcI8RsD8XEAuoBnpd4F9iw3njgnAuYAD5iZ7qwwwy62s0zMisB+EzV97kBeK3rotvHmE/lAN8ksn19FjPWQBKVXBcD4++8V" +
            "d2DAfKJxIWY+wGOB/wHDxgmzMyh4B+GTAuzvEghXn8nrXTpefCKf4QsqEFkO3DeI15wHTg3adhA+K2L2QCtF+nEGIt8n936bUUcU" +
            "rc6LwP12HZs107Y9ir/LHMsImGdRf6EVQIorEAnwHrn3RA0hx1oBZKkp+bzdcxD6gC3WZ6fVa/l8kRP1uIjYWVVYGX9/MrCjjJLv" +
            "sLrLpc62Vg89fGBTJJezL8FUZ/WJNO2xKsUnmgHsFl30/oTJiDJE/e7Q5kYTYAfgrcABG/SOGjxdJ+5MAehF4KigHa+3WupdLyAn" +
            "efG5YKLilImLR0NUY/FRfMC9dXBjDDwpbS3LEHr80yYkF4AyPbgXgnccpUzl2cDM0Yo7vcPzZcCba+zIQfiyiM+9QVsaemyXPhcL" +
            "B64G/gr8x35XAadLP3OAu4Nk3ABwh+Wfwv5yNrYO0YNVE/Ux6ezOGsMAH9Q7Gcku7recUVLo8W0Bcg3wafHGw2MYuAI4D3iZ9NTu" +
            "ADA/gwMaVwuQesI31+HhesebhdiVKaHHaeYGFAyAYgDQnhSgiuKQbgV6gnd3AW+yPiaZK3GD0fUZ4OhqQPJBr5SOr6sDIH/ncmmv" +
            "J8Ei+fXvhVgnfovpleMpLSE9LHUK9vusWD+s3k4Jmr8CvBv4UwLIfcAHs4KUlLL4eh0AaeixJyH0iFMm5pARv938KS1TgX/Yc89t" +
            "f0ja8bY+Iv3tMnFLE8W9wMliWCoiNUnOD9ah9NNCj2UBQGHo4cpzvemtLrvuMp2zSqxhv4VCsYGRtz43mosS2wQdJVnPrwJXAi9Y" +
            "/anAD8mwJO7of0fQ/XydUbab8gulze2SX4oCsH4p9a4N+nYv+2ThngPA21M48nrhyGHLTpwmY+u29/NhxBBnIMpLvk7XwZXlg8C/" +
            "7N47zLoUhSgn/nZ590IjNi9tRcBfLFXi3L4kAMg54bbAvK8zv67Ljj8Yl8aBqEZxRt0B9e/EKBqRB8xf8bI8qOezeJ/pK4xTzhJR" +
            "VRDWJbSVl1/PN20DjrD7OwJRjIFfCc3dPuZqAGpECWcU4CLTC06Mg7DbQCoGxIepkrsNdBeVOQFH5qzueulznt3T48/S17vsvXwl" +
            "gIZTxK3Wkhcz/qTdO4bkZH2YKlkCTLMxeaokZ9ywWcRueRnFP2hjmCs5J2//OUqLnABv9tRvNQA1KgXqM7pOuOoT4tSpvnrIsgkF" +
            "c/Lmp4Qoa0V3LQyA8ZzT34DfWP+TLWbTydgjunGKZy4qATQo550NjPF8Rp2jFljoURBFmTPR+ZHd22uzHIko+Pu/sFTtAHBjinqI" +
            "gBUWB37DXIJIdJA7i0gmo6KZ/5KY2m/WyUlRAlD3SPsrE9qPJGg+KYNePKbGsXmfN8h4VmThoP1yPrkOYHzWLzVr8UebyaJww8Uy" +
            "o6FSf9BEJEqxpg5afwWaNJmWVJ6X85lZuOHlwLWvh3PWmK5BTDcC0ukWevS6BQk4TnVUknUMrVuaL1au7Jbzo7Nw0EtyPr0Gf8gV" +
            "8goDZzDBCESiS5aliFE+A3HFBvhqSu+0cgAVGwCQm+JOi3f8/EZz839iHKymdql5tsNNTtgXE+LNSVmszRkyM49V6TzqGr3HSzsD" +
            "sf5cQk5nIc3fwJATp9XHsyELBw0Ycb7q0BHIey4heR6WKQLKCwaEv/ddi7P2iggtZ+w2mB8h50NZRWyfiNi0QITyGfRDv7DuCRJW" +
            "uMjdC1wtg7vIJiNPc78ECA3RvhCgmJElFlVaA3b+OvEznJMuMwIXJWTiXLfsBP4ufsp5IkJD9nurJePdeixmbPYJvTG0aCFBw+LN" +
            "RmZ1dgn7HSvsdy5wi8VRN4nFihKs2M/k3uVBrjgyf2t9mdCjWeW4JJ/IQTrFkmKzJLSILFrWrXS+AfM5UawbNE2ZoKhnS154KEhr" +
            "5iQSd9AOAm+rdqWhjuI68nYOX7t7Rf6mWqDmqwafkpd12fiaoKEhY8XjyxDjAPxc2rkpeObedo+A1My90z7u+2SMi0KAng/M7V2m" +
            "UJdx+MrGIg7fQf/RCukQvz9fxOaAZRMj0X1QWn5x4HupYUGvToB+LbTOCx92U9reosQ/DXxLQHvGlKlf/zjjLHsfW2QAa4JcdWRK" +
            "cj8jS89hvnq0AXpUxveBJDN3pCS49SgkXD9jZj/LLoqQi4bNjJ8pz32QiyktM89tog7yPh4RGs9Oq+S+SB8jX+Q4QHm5PqfKTKPX" +
            "2yAg94iiHsuPWWLJGjhAC9Icpg7xCe4IQgEXva/VoEDddTjRxMjDj6uDtnIJ/lizQo17GFmlXZI183cFh++Y6KH2DUq5IBE3aKB3" +
            "NzDvXY+ZX8Ord9uWdb9zkrvZRGlTwKw6dEMk4G4VUXvaQpmIsdmX6HQuMCP0lKVco2peTkuf1irvsy1IdQfyfkZ2g43l5s3pjHyy" +
            "VbX+aNQMh18l+ja/W2UCxgKkuEFM0FC59x0k7v+s5dUbzZtZWurTUAfgugCkTYzsL8wxDr6vH83Zcm75XuDF95k/RuBxtzVIX0zw" +
            "4u8Uj5t2BUkV92LJLOgexZspbYBqa5BcJ82ktHusING9/1tDswLYluckKK2q/FTErZ/SIkBbc1Gol6C08nGLBJAxE+UVIOKxnqnx" +
            "Ina+UluY4JsWKv8HB6L3rBnZ4HgAAAAASUVORK5CYII=";
    static final String ZIP =
            "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAJMklEQVR42u2da6xcVRXHf/vMuaUPQd4EJaK0aprWR8BCQEmMUjSK" +
            "ifjFBBMEDSkaFJsAIUB4hRAUNCZQFRUIGINPQET6wWhUPkhDSkJaYmLDB7WIFRtNL7S9t+fhh712Zt3NOTNn5pw5M3Nnr+Rk7mPu" +
            "PWev/9r/9dhr74HBxcjremA7MA9kQD5FVwosAg/LWDpqXK1KZ8D3R/L6NuCPwJnAiikDwI0jAt4PnAj8BohlHBMtsbx+RwazMGWW" +
            "719H5PUGb3ytiRni/TmwA9ikBvHcFFiPARLgdOAMNRtSUfzngUfk62SSBwGwU1nR38fFn0PKVzzrz0ThCfDRtmdC3BAoa4CDaoZM" +
            "Kn0m4rP853fXL4EPAbvFP6bTAABiRdmEA5CpYKEouEiBNwO/Bs4DXpGfj5RaI4LoiDAF3g78Smb1yHUUAHgjCIkEGI/KbDGj9HEB" +
            "gGJaPgJ8SsLtdJSJWgCgWOYEhCuBG2VWxAGA8URNdwCXCiBzAYB2cx7nmB8ALhAQ4gBAuyA4IH4BvEdmRScA0J5EEg25HOEtMiui" +
            "AEC7IKTYOtKTkiPkTURGAYDBc4SzgJ8o/ZkAQPs5wkXAd1WOEAAYQ46wpYkcIQBQP0e4rA4IAYD6OcIPgc0CQhQA6C95gyAY0eHP" +
            "JUfIB9VpNKP0kdJdH6hz6XWEO4cJTeMZBOAfQh9NZbMuUXurfJ8FAIolFet8HNgGXEi9MrMBTlO5QDbsdJw17l8ArhLlR0MqPgdW" +
            "Ay8qyzcBgOoKdNxdZ9F9oQmHPosA5IqOqDEDGvEhswhAE+Fo3lQ4GxKxMUsAIAAw2xJXBCny+M93YB0VU+fLXGdlTtgU5BVZv/yg" +
            "HwAdlbZrSbybzM+g8c57eklKwtqePaZxH8tPgXXAp4ENdJfi1qn3nYgtRiUzNgNiGbuTdcBP5fevS5L2OPASQ/SYuum1FXiN6d6E" +
            "Mc7rNdEhZXmD6TFltgDfK6AcCrguXSaWn/eweko430/wihjmSuD+IjoyJdPrJGAPcHSTWd+EiTOaqGI0qFvwqy7Gu4x7Hngn8KpP" +
            "01EJ9WzG1riXq/LdWGOlg8PAAWA/sA/4p3w9T7cPKFazP614D9dTtLmIisqc8NqG0m3XNfAEcAv191856zkG2yR1LN2FkcuB59U0" +
            "d/f6jNxbdzDkwLeBF4CXgX+J8g9ht686a4+BVaLAtdhVr4/IFat7VylbrB0kL7idpfuo6u5CvL9h610p0zkXJefYnv4iuVQ9S6a4" +
            "+pQa998I/Fj9r6yCDm4vMvq2MuE5udcKxbnDXK6G/6YCDl4tv/PvdVTJMx0vyphT/9+o+8SKciKPsnYDnwO+pELModiirWqo8RRZ" +
            "1eGVRSMLBf9HO0m9bpv3oMekIEbPe/B5ogy3I1HiauCbDNmk1RYAh+huBa3rOBMJkY+jXl2/TI4F3iF+JhP/sEc5Yg1sDHwLuBi7" +
            "u3JgEEYNgLPSDwP30v84AOf4ngMe9KwzEuW/F9sQ5ULIpvIP57RvAb6mfr4I7BIOf7KAcgxwtwAwcRTkAFgvV1V5pIB6jPD1Q8Lr" +
            "qQrzmnbwTvFz4kvOwu6c/CTwtIq0XC7xB+A/UpoYqDWlLSesd6OXXYdV1vhnGWTmZee3Yg8IaXSTRIFvwEu2FuX1Zs9POGUfAP6q" +
            "xjpxPqCf803F8p6WkFXnC473zwOup4GO5AoBQ1EUh/iGoyU5M4oGM+C/dShinOIil/3AFSztsTEqxHxIWeU4zqbIKe6kcPH+mmkG" +
            "IAK+LOl/VEA9dwPvYsgG2AbkiID+AvZMDO17nAGd3GMGjZ2CelFPDPwI+FkJ9XxcwElaet7MC5ldUpcAt3kKdlHY6arUYKZlBjjL" +
            "/xvwVboLQHpgxwE/YIiu4xqyRoBeqTLfXcAngGe9Qpx7zgtUZDYVMyBXMf8Xgf95UY+L+e/D9l+O2vHq6Oc+KeqtkOjmL6L41KNH" +
            "o2bq1cNY/zgBSFUW+bsS6vkscEmL1OM4/Xm5irLw1Ivq3C6ZjZNeiijKdndhz2rzB5Zh9+Juo1q5d9Qhc64y344yoAy4FrtPbOgZ" +
            "Go2BelyJ9jIpqmnrc5z6feCElrm/SOGZ97ULQ9+NXYD/hvx8aHqMx0Q9N8k0L6KeLZLyJ2OaoUULUR1sG/om7ALPxdiFmtq+KR6D" +
            "8v8EfL2AelwLzD0tOd0yjt8KfEwy22MkEjsee1bqKm88tZ8xbtGq3OL0F1i6YmQU9TyIXWwZRZm5agligwDQr040Ve3pzvq3YhuV" +
            "Yi/RSYDrgPPpHgmTV1RY03JInlefD6RPTWlU4haV/wT23B1f+SnwAeAur/A1LolUqWHkNDhqAFwYuU+ca1GL3kqJJg7QLTPnfSw/" +
            "x1Ylp36DyagH4MLILcC/eWNnmKu7XKIKXlW4OgeeAs6hwbN7lhsALkp4ALuaVNYTlGDXXQeVRZaBxCO2foDfVrDsQRyqoaHDkmaB" +
            "gqDbrxM1RBWmBDR9D93zafqUHCLve7PcADhI/T25lFCXfx/dT+Qo6nDJ379e8v7FSQCgiU4DF8LdJHWfJjsYcuB93hi2YZc1O4qi" +
            "Uslg3fPo2fMotn8/8t6/wXv+pim5EgD7G1CWG+xGuUadwW4awM8Y4IMtJnq56LQvAE7pz9Dc4nfGaDZv+Hxddh9T4nvSiv+3CQMx" +
            "otNK7OIe9jG6nxPjn6/jdwBnM3r10kNK9zyJxzzd9gUgwnZ57SDs86p77RBdFkaBpk+svQa4Brs8eBrdj/9Yof42Xy5J0RBSpodF" +
            "YC920eYeibgKd5CaCgmPmxWnSN0mkzKAc6yvYHeMHGK2tqmuAn4PnCo/3409TzSS0HcfSxfwB4qCYGmtPhVFO1nw4vE9tPCBNxMm" +
            "HS8XWcC22Pjv6RmE9EvE/LN1ooIygBFrODiDM8AURFu6tbKvUVbNhPM+od40fIpS0wBkJXoYSAfhtJQxSwAgABAACBIACAAECQAE" +
            "AIIEAAIAQQIAAYAgLUpTbSn6c9mXu5T1JY0NgBy7ANHYieITLm6Mh5mAzw/IsTvEn6G7bjBLRxefTM02yWEBcOe0ZdgNyufOMI27" +
            "7uykDQDcMtxO4Gy6HdDpjCq/o3Sw09PRyKImg23320toOXHXXtGJaSOydHy3HthO9xTxWVO6OzV+O93TwAb2Bf8H+s+HA3bHQwgA" +
            "AAAASUVORK5CYII=";
    static final String DUPLICATE =
            "iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAYAAADDPmHLAAAInklEQVR42u2d3W8UVRiHn92d0hYoKjGiCX+CiV/BS2OChRJpaQG/" +
            "iMYLr8ULE9TEGGM0wQsTE+XCxBsNUigBhfiJXniniCJyb+RCpbRFEKiU3e6uF/OezOkwbfdjZufM7PtLTiZdZXfmzDPn/M57znsG" +
            "3FNByipgH1AGakBVjmkXcx43gA+BATnvIqpY5MnxSaAOVKxKrzpQbBDqwBcCq0IQk0py3C0VbVqAukOlZp1bHTgBrMwiBJ7D5zYv" +
            "XYFRGbiecgXXgD5ghVV/FWAQ+BTYDszKOdYUgPa9ANLU9gDvA69Lc1tNqWWaBfYArwqgJSkVYJMFwbWsQOCRHV21Spq6Fvq7aHmV" +
            "QeAoMJaVliBL/VVJWoUea6TQyeLJsRQ6r4p8Vgx1B31y84sKQDxyyQSa8ykAbwLfCwR16RoMBCtdh0CHLe0ZQoC/pMk/K+bQdAdD" +
            "0h2sdhkCBaB9rQEuy1P/m3RRpmvYLC2BsxAoAPENV6eAjcBpC4J54BHgiKueQAGIz5+sAC5K0/+rQGA8wSbgmIueQAGIT1UxgtPA" +
            "FuCMBYEdJxhwCQIFIH4IisCFRTzBJteMoQKQzOigBMxI/x/lCQ4D/S5AoAAk2x3MLOIJhoDjLngCBSD57mAaeDQEQUVags/S9gQK" +
            "QPLdQRE4LzGBsyFPMJi2J1AAOucJpkNxgrrlCSbS6g4UgM52BzPSEpxmYdh4S1pxAgWg893BTMgTYHmCo/jrHToGgcsA2EuvzJKw" +
            "vEAwuYgn2CwQdMwYugyAJ+fXL0cvRy2B8QSDRIeND3eqJXAZgH/xp1rPyfFaDj3BlNzwsCfYjD+B5ESwKC2V8GfQelm4EDPN8wF4" +
            "RW7UnByfD/33Vh7AO4Ff5PvKBKuNvyLhJeetfGmnlmDVpJJvyLHcwL/JsicYivAEQyQ8gVRs4f/v9NKrsDFcqhQzCMJynmAwSU/g" +
            "tXCyaywQXJFpMa5Yf2dp1GDmDqbkhp8A7pdWwPYEYwS5EbVOAWCeqD5grzRLBUefpBP46/bnyFByRgiCixIn+BK4LwTBUWAnHV5y" +
            "bszNE7i1MnexYiJqcRunJEzgUr9zB/6ikrAx/I4YE1Kb+YL1BPlwVQefnqo8KSPAJzJ6qGXQE4S7gzMhY7hRPEEsYeNmPID5MVNm" +
            "ZWxeSrmyBmS8bICuAKPAOLAr493BNH6I2HiCMgtXG48B/7VzfV6LJ+cB7wHvSuWnlas3B7wMvMDCXL2yVM44fpr5jRx6AjsXsWVP" +
            "0E549R/8tW9p63JEt1ayWoIJgeB6hiGYxJ8x/Aa4JwTBMYH9aivX107/YXLlPNLJ1euxfj+q0oqWJziQsCdIOiDmycMWnkCatzxB" +
            "S3GCdgBwLVevKhW2F/iWIJnU9gS9VsAozuGnCdokdX3z8lsXgIeAn4ieRWzaGOZlhg0LhN+Bd2S4ZAdTjCd4KmZP0A/cKsAl7YWM" +
            "v3kW+Bh4gJvzDownaCgYlicAjG4BLgHDUiEPhiCYEAhadc9162bUgbeANzp4fUUBuGR1E0ULgoOW52E5CPIIgMnV+xvYhr/8eoMF" +
            "wYhU0mNSkc2Gjc2TbprnNGYpe63ux76XFWCrjBomGmmV8jrPbG7MpFTIj5ZprEjrcLBFTzAjFdvjQP3ZcRks07i+Gz3AUhG1bcDn" +
            "oZZg1IoTlBvoDswI4oiYrodxYxrabFzVZ0FRVwACCIoWBMdCEIxJS/B0A56gbrUA24HbHKi/kpz3i8BrnQ4EZUVmvv289P/HIyAY" +
            "Bx5vcHRgnvhLDl3jbCOGr5s8wFIRta3AyVAwZUQgWNHAONqYv4IDxbNGAS2bCLoIAtMdjACnQsEUM0RsdCcP1wJhCkAT3YHxBKes" +
            "brAsnx2gi1bjduNy46rlCYYJwqqFkDHs6wYIujU1zEBwQSA4GeoORoD9BBNIRQUg355gOMIT7AAO5R2Cbk8OtZdkbwtBYDzBeJ49" +
            "gWYHN+YJDpGBbV8VgHg8wQg3z7cP59UTKADREGxdJE6QO0+gAERD0DWeQAFY3hOcyrMnUACa9wTzlifIfLBIAVgegkn8FTYnIzzB" +
            "wax7AgWgMQhm5Ib/TPTcQWYhUADa9wTbSXGfPwWg891BVJzAJKRmzhMoAPF5glEyOIuoALTuCUbFE0TFCTLjCfIIQCc2r/Ks7sB4" +
            "Ajs1fYKMBIuKOX1KO5Wrdx4/a/cHgo0tzRrDpBNSY1EeVwX34W8a4ZFsKnidYI+CXfjJmfcS7FQyysJNKpzcuCoPAIRz9fYAz1l/" +
            "Jy3zUul1BCt07bDxfuAZVyHIAwB2rl5NbsS6FLsfc5M9/DyDHdI6HJDP5hWAeDVFsDWMCzDaLZNJ01obaq0UgJieNoCP8HfJ2ED6" +
            "uXoFgo2rVlqfObtpZZYBMJV6WVz3XQRbrKZZn3PAS/gbV1WtOIECkOBTZ4ZkruhSViovT6MAF1K1zSYNngKQDghp97U1R86jYelc" +
            "QJdLAVAAVAqASgFQKQAqBUClAKgUAJUCoFIAVAqASgFQKQAqBUClAKgUAJUCoFIAVAqAKjfytApSUSHG72lrNbQCkI7iWjU8Hzoq" +
            "ABnRGinVNluDIv7OJGsVgGzIZDLvBN6WJ7ddH1bDz0U0+xUoABlQP3B7zN9ZFRi69u3h2roELcCfCoDbugacI3hRZZzm8mv8l2Oa" +
            "Da0UAIdk9jSYkJsU5x5G5oZfUQ/gvq5LSULFZsBSANJRkmnsNW0B3Jcz6eM6F9DlUgAUAJUCoFIAVAqASgFQKQAqBUClAKgUAJUC" +
            "oFIAVAqASgFQKQAqBUCVP7WzIij8SlVVBuujHQDsV7SqfFWsusk9AKvxU5JWZemCE5Z5i+hAHgGIekXrbvURN6mGn/pl5+rl4r2B" +
            "PSxcctwrRbX0A1PH4dXXzZzYnwSvQjUXVtf7vKgZrFuGcMr63Lk+q9EL+gP/pcx3W91AQUtkMXVTAz4A9olZdu6B+R82Lt9ymSPA" +
            "NwAAAABJRU5ErkJggg==";
}
BOOKSHELF_EOF
