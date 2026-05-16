  max_graph_drv=10;
  graph_drv:array[0..max_graph_drv] of string[10]=(
            '','CGA','MCGA','EGA','EGA64','EGAMono','IBM8514','HercMono',
            'ATT400','VGA','PC3270');

  siz_compatib_drv=32;
  compatib_drv:array[1..siz_compatib_drv] of byte=(
               cga         ,                              255,
               mcga        ,cga,                          255,
               ega         ,cga,ega64,egamono,            255,
               ega64       ,cga,egamono,                  255,
               egamono     ,                              255,
               ibm8514     ,                              255,
               hercmono    ,                              255,
               att400      ,cga,                          255,
               vga         ,cga,mcga,ega,ega64,egamono,   255,
               pc3270      ,                              255);

  max_res_tab=8;
  res_tab:array[1..max_res_tab] of string[10]=(
          '320x200','640x200','640x480','640x350','720x348','640x400',
          '720x350','1024x768');

  pal_coul_tab:array[0..4] of array[1..3] of byte=(
               (LightGreen,LightRed,Yellow),
               (LightCyan,LightMagenta,White),
               (Green,Red,Brown),
               (Cyan,Magenta,LightGray),
               (Black,White,0));

  max_pal_tab=11;
  pal_tab:array[0..max_pal_tab] of string[46]=(
          'Vert Clair, Rouge Clair, Jaune; 1 page',
          'Cyan Clair, Magenta Clair, Blanc; 1 page',
          'Vert, Rouge, Brun; 1 page',
          'Cyan, Magenta, Gris Clair; 1 page',
          '1 page',
          '16 couleurs 4 pages',
          '16 couleurs 2 pages',
          '16 couleurs 1 page',
          '4 couleurs 1 page',
          '64K sur carte, 1 page; 256K sur carte, 2 pages',
          '2 pages',
          '256 couleurs');

type
  t_graph_mod=record
    drv_ord:byte;
    mod_lib:string[12];
    res_num:byte;
    pal_num:byte;
  end;

const
  max_graph_mod=29;
  graph_mod:array[1..max_graph_mod] of t_graph_mod=(
            (drv_ord:1;mod_lib:'CGAC0';res_num:1;pal_num:0),
            (drv_ord:1;mod_lib:'CGAC1';res_num:1;pal_num:1),
            (drv_ord:1;mod_lib:'CGAC2';res_num:1;pal_num:2),
            (drv_ord:1;mod_lib:'CGAC3';res_num:1;pal_num:3),
            (drv_ord:1;mod_lib:'CGAHi';res_num:2;pal_num:4),
            (drv_ord:2;mod_lib:'MCGAC0';res_num:1;pal_num:0),
            (drv_ord:2;mod_lib:'MCGAC1';res_num:1;pal_num:1),
            (drv_ord:2;mod_lib:'MCGAC2';res_num:1;pal_num:2),
            (drv_ord:2;mod_lib:'MCGAC3';res_num:1;pal_num:3),
            (drv_ord:2;mod_lib:'MCGAMed';res_num:2;pal_num:4),
            (drv_ord:2;mod_lib:'MCGAHi';res_num:3;pal_num:4),
            (drv_ord:3;mod_lib:'EGALo';res_num:2;pal_num:5),
            (drv_ord:3;mod_lib:'EGAHi';res_num:4;pal_num:6),
            (drv_ord:4;mod_lib:'EGA64Lo';res_num:2;pal_num:7),
            (drv_ord:4;mod_lib:'EGA64Hi';res_num:4;pal_num:8),
            (drv_ord:5;mod_lib:'EGAMonoHi';res_num:4;pal_num:9),
            (drv_ord:7;mod_lib:'HercMonoHi';res_num:5;pal_num:10),
            (drv_ord:8;mod_lib:'ATT400C0';res_num:1;pal_num:0),
            (drv_ord:8;mod_lib:'ATT400C1';res_num:1;pal_num:1),
            (drv_ord:8;mod_lib:'ATT400C2';res_num:1;pal_num:2),
            (drv_ord:8;mod_lib:'ATT400C3';res_num:1;pal_num:3),
            (drv_ord:8;mod_lib:'ATT400Med';res_num:2;pal_num:4),
            (drv_ord:8;mod_lib:'ATT400Hi';res_num:6;pal_num:4),
            (drv_ord:9;mod_lib:'VGALo';res_num:2;pal_num:5),
            (drv_ord:9;mod_lib:'VGAMed';res_num:4;pal_num:6),
            (drv_ord:9;mod_lib:'VGAHi';res_num:3;pal_num:7),
            (drv_ord:10;mod_lib:'PC3270Hi';res_num:7;pal_num:4),
            (drv_ord:6;mod_lib:'IBM8514LO';res_num:3;pal_num:11),
            (drv_ord:6;mod_lib:'IBM8514HI';res_num:8;pal_num:11)
  );

  color_lib:array[0..15] of string[16]=(
            'Noir','Bleu','Vert','Cyan','Rouge','Magenta','Brun','Gris Clair',
            'Gris Fonc‚','Bleu Clair','Vert Clair','Cyan Clair','Rouge Clair',
            'Magenta Clair','Jaune','Blanc');

  max_graph_typ=3;
  graph_typ_tab:array[1..max_graph_typ] of string[20]=(
                'Histogramme 3D','Histogramme 2D','Courbe');
