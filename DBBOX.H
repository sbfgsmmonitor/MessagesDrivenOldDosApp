#include "dbrun.h"

#define  BX_RIGHT_ARROW  16
#define  BX_LEFT_ARROW   17
#define  BX_UP_ARROW     30
#define  BX_DOWN_ARROW   31

/*  t_box_proc=function(var wstr:string):boolean; */
typedef char far * pstring;
enum t_typ_box {select_box,input_box,check_box};
/*  t_box_select=procedure(var wcontext;wlin:word;whilite:boolean); */
/*  t_exit_select=function(var wcontext;wlin:word):boolean;         */
struct t_input_box {
    byte b_typ;
    byte b_col,b_lin,b_len;
    byte b_lstr;
    pstring b_pstr;
    struct t_input_box far *next_box;
    struct t_input_box far *prev_box;
    byte b_cur_prn,b_cur_char;
    union {
      struct {      /* input_box  */
          boolean b_right_arrow,b_left_arrow;
          boolean pascal far (*b_out_proc)(pointer);
        } u_inp;
      word b_nmsg;  /* check_box  */
      struct {      /* select_box */
          byte b_hei;
          boolean b_select,b_draw,b_draw_frame,b_up_arrow,b_down_arrow;
          void pascal far (*b_in_print)(pointer,word,boolean);
          pointer b_prn_context;
          boolean pascal far (*b_exit_sel)(pointer,word);
          word b_imax,b_itab;
          byte b_iofs;
          boolean b_is_drop,b_stat;
        } u_sel;
    } u_box;
  };
typedef struct t_input_box far *  p_input_box;
struct t_box_man {
    p_input_box first_box,last_box,cur_box;
    struct t_box_man far *prev_box_man;
  };
typedef struct t_box_man far *  p_box_man;

extern p_box_man last_box_man;

