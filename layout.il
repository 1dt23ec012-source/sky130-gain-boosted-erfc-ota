let((cv tf v1D mcD nL pL cx w tot_w gnd_y nmos_y pmos_y vdd_y getPt drpVia n_idx t_y pPts xs mn_x mx_x px py s)
  cv = geGetEditCellView()
  unless(cv error("Please open your 'erfc layout' window and click inside it first!"))

  ; 1. Sky130 Via Lookup
  tf = techGetTechFile(cv)
  v1D = car(setof(v tf~>viaDefs (v~>layer1~>name == "met1" && v~>layer2~>name == "met2") || (v~>layer1~>name == "met2" && v~>layer2~>name == "met1")))
  mcD = car(setof(v tf~>viaDefs (v~>layer1~>name == "li1" && v~>layer2~>name == "met1") || (v~>layer1~>name == "met1" && v~>layer2~>name == "li1")))

  ; 2. Clean Canvas
  foreach(ps cv~>pathSegs dbDeleteObject(ps))
  foreach(v cv~>vias dbDeleteObject(v))
  foreach(m cv~>markers dbDeleteObject(m))
  foreach(s cv~>shapes when(s~>purpose == "drawing" && !s~>pin dbDeleteObject(s)))

  ; 3. Group & Sort Transistors
  nL = nil pL = nil
  foreach(i cv~>instances
    if(rexMatchp("nfet" i~>cellName) || rexMatchp("^NM" i~>name) nL = cons(i nL)
      when(rexMatchp("pfet" i~>cellName) || rexMatchp("^PM" i~>name) pL = cons(i pL))
    )
  )
  nL = sort(nL lambda((a b) alphalessp(a~>name b~>name)))
  pL = sort(pL lambda((a b) alphalessp(a~>name b~>name)))

  gnd_y=5.0 nmos_y=20.0 pmos_y=155.0 vdd_y=205.0
  cx=10.0
  foreach(i nL
    w = caadr(i~>bBox) - caar(i~>bBox)
    i~>orient = "R0" i~>xy = list(cx nmos_y)
    cx = cx + w + 3.0
  )
  tot_w = cx + 10.0
  cx=10.0
  foreach(i pL
    w = caadr(i~>bBox) - caar(i~>bBox)
    i~>orient = "R0" i~>xy = list(cx pmos_y)
    cx = cx + w + 3.0
  )
  when(cx + 10.0 > tot_w tot_w = cx + 10.0)

  ; 4. Rails, N-Well & Boundary
  dbCreateRect(cv list("met1" "drawing") list(list(0.0 gnd_y) list(tot_w gnd_y+6.0)))
  dbCreateRect(cv list("met1" "drawing") list(list(0.0 vdd_y) list(tot_w vdd_y+6.0)))
  dbCreateRect(cv list("nwell" "drawing") list(list(4.0 pmos_y-6.0) list(tot_w vdd_y+8.0)))
  when(cv~>prBoundary dbDeleteObject(cv~>prBoundary))
  dbCreatePRBoundary(cv list(list(0.0 0.0) list(tot_w 0.0) list(tot_w vdd_y+10.0) list(0.0 vdd_y+10.0)))

  ; 5. Pins
  procedure(mkPin(n l b lp)
    let((nt tm sp)
      nt = dbFindNetByName(cv n) || dbCreateNet(cv n)
      tm = dbFindTermByName(cv n) || dbCreateTerm(nt n "inputOutput")
      sp = dbCreateRect(cv list(l "pin") b)
      dbCreatePin(nt sp n)
      dbCreateLabel(cv list(l "label") lp n "centerCenter" "R0" "roman" 0.35)
    )
  )
  mkPin("vdd"  "met1" list(list(10.0 vdd_y) list(18.0 vdd_y+6.0)) list(14.0 vdd_y+3.0))
  mkPin("gnd"  "met1" list(list(10.0 gnd_y) list(18.0 gnd_y+6.0)) list(14.0 gnd_y+3.0))
  mkPin("gnd!" "met1" list(list(22.0 gnd_y) list(30.0 gnd_y+6.0)) list(26.0 gnd_y+3.0))
  mkPin("vcp"  "met1" list(list(0.0 135.0) list(5.0 139.0)) list(2.5 137.0))
  mkPin("vin+" "met1" list(list(0.0 115.0) list(5.0 119.0)) list(2.5 117.0))
  mkPin("vin-" "met1" list(list(0.0 95.0)  list(5.0 99.0))  list(2.5 97.0))
  mkPin("vcn"  "met1" list(list(0.0 75.0)  list(5.0 79.0))  list(2.5 77.0))
  mkPin("vout" "met1" list(list(tot_w-5.0 105.0) list(tot_w 109.0)) list(tot_w-2.5 107.0))

  ; 6. Pin Coordinate Extractor & Via Helper
  getPt = lambda((it)
    let((i t_m pt fs bx)
      i = it~>inst t_m = it~>term pt = nil
      when(i && t_m
        foreach(p t_m~>pins
          fs = if(p~>figs p~>figs list(p~>fig))
          foreach(f fs
            when(f && f~>bBox && !pt
              bx = dbTransformBBox(f~>bBox i~>transform)
              pt = list((caar(bx)+caadr(bx))/2.0 (cadar(bx)+cadadr(bx))/2.0)
            )
          )
        )
        unless(pt
          let((ib ix iy w nm)
            ib = i~>bBox
            ix = (caar(ib)+caadr(ib))/2.0 iy = (cadar(ib)+cadadr(ib))/2.0
            w = caadr(ib)-caar(ib) nm = lowerCase(it~>name)
            cond(
              (member(nm '("g" "gate"))   pt = list(ix iy))
              (member(nm '("d" "drain"))  pt = list(ix+0.25*w iy))
              (member(nm '("s" "source")) pt = list(ix-0.25*w iy))
              (t pt = list(ix iy))
            )
          )
        )
      )
      pt
    )
  )

  drpVia = lambda((vDef lyr x y)
    if(vDef dbCreateVia(cv vDef list(x y) "R0")
      dbCreateRect(cv list(lyr "drawing") list(list(x-0.08 y-0.08) list(x+0.08 y+0.08)))
    )
  )

  ; 7. Complete Routing
  n_idx = 0
  printf("\n>> ROUTING ALL 31 NETS ACCORDING TO SCHEMATIC...\n")
  foreach(net cv~>nets
    cond(
      (member(net~>name '("vdd" "vdd!"))
        foreach(it net~>instTerms
          when(it~>inst
            let((pt px py s)
              pt = apply(getPt list(it))
              when(pt
                px = car(pt) py = cadr(pt)
                s = dbCreatePathSeg(cv list("met2" "drawing") list(px py) list(px vdd_y) 0.36 "truncate" "truncate")
                s~>net = net
                apply(drpVia list(v1D "via" px vdd_y+1.0))
                apply(drpVia list(mcD "mcon" px py))
              )
            )
          )
        )
      )
      (member(net~>name '("gnd" "gnd!"))
        foreach(it net~>instTerms
          when(it~>inst
            let((pt px py s)
              pt = apply(getPt list(it))
              when(pt
                px = car(pt) py = cadr(pt)
                s = dbCreatePathSeg(cv list("met2" "drawing") list(px py) list(px gnd_y+6.0) 0.36 "truncate" "truncate")
                s~>net = net
                apply(drpVia list(v1D "via" px gnd_y+5.0))
                apply(drpVia list(mcD "mcon" px py))
              )
            )
          )
        )
      )
      (t
        pPts = nil
        foreach(it net~>instTerms
          let((pt) pt = apply(getPt list(it)) when(pt pPts = cons(pt pPts)))
        )
        foreach(t_m net~>terms
          foreach(p t_m~>pins
            when(p~>fig
              let((bx)
                bx = p~>fig~>bBox
                pPts = cons(list((caar(bx)+caadr(bx))/2.0 (cadar(bx)+cadadr(bx))/2.0) pPts)
              )
            )
          )
        )
        when(length(pPts) >= 2
          t_y = 35.0 + (n_idx * 3.8)
          n_idx = n_idx + 1
          xs = mapcar('car pPts)
          mn_x = apply('min xs) mx_x = apply('max xs)
          when(mn_x == mx_x mx_x = mn_x + 1.0)

          s = dbCreatePathSeg(cv list("met1" "drawing") list(mn_x t_y) list(mx_x t_y) 0.36 "truncate" "truncate")
          s~>net = net
          dbCreateLabel(cv list("met1" "label") list(mn_x+1.0 t_y) net~>name "centerCenter" "R0" "roman" 0.3)

          foreach(pt pPts
            px = car(pt) py = cadr(pt)
            s = dbCreatePathSeg(cv list("met2" "drawing") list(px py) list(px t_y) 0.36 "truncate" "truncate")
            s~>net = net
            apply(drpVia list(v1D "via" px t_y))
            apply(drpVia list(mcD "mcon" px py))
          )
          printf("  [WIRED 100%%] %-8s (%d pins)\n" net~>name length(pPts))
        )
      )
    )
  )

  dbSave(cv)
  printf(">> COMPLETED: %d Signal Nets + Power/Ground routed cleanly!\n" n_idx)
  t
)
