#include "dbbox.h"

/* Unit DBRUN */
extern byte pascal far sys_mouse_col(void);
extern byte pascal far sys_mouse_lin(void);

/* Unit DBBOX (implementation) */
extern void pascal post_quit_box_message(word);
extern void pascal goto_prev_box(p_input_box);
extern void pascal goto_next_box(p_input_box);
extern void pascal print_in_box(p_input_box);
extern void pascal draw_input_box(p_input_box);
extern void pascal mouse_cursor(p_input_box);
extern void pascal x_print_in_box(p_input_box,boolean);
extern void pascal new_cursor_box(p_input_box,byte);
extern void pascal deselect_drop_box(p_input_box);

#define xx last_box_man->cur_box
#define len_b_pstr (byte) *((char far *) (xx->b_pstr))
#define xxx xx->u_box.u_sel
#define xxy xx->u_box.u_inp

void pascal key_check_box(void)
{
  word nmsg;

  switch(mov_exit) {
    case mov_cr:
      nmsg=xx->u_box.b_nmsg;
      post_quit_box_message(nmsg);
      break;
    case mov_up:
    case mov_left:
    case mov_stab:
      goto_prev_box(xx);
      break;
    case mov_down:
    case mov_right:
    case mov_tab:
      goto_next_box(xx);
      break;
  }
}

void pascal key_input_box(void)
{
  switch(mov_exit) {
    case mov_cr:
      if ((xxy.b_out_proc)(xx->b_pstr))
          goto_next_box(xx);
      break;
    case mov_down:
    case mov_tab:
      goto_next_box(xx);
      break;
    case mov_up:
    case mov_stab:
      goto_prev_box(xx);
      break;
    case mov_left:
      if (xx->b_cur_char==1)
          write_char(BELL);
        else
          if (xx->b_cur_prn==xx->b_cur_char)
              {
                xx->b_cur_prn--;
                xx->b_cur_char--;
                print_in_box(xx);
              }
            else
              new_cursor_box(xx,xx->b_cur_char-1);
      break;
    case mov_right:
      if (xx->b_cur_char>len_b_pstr)
          write_char(BELL);
        else
          if (xx->b_cur_char==xx->b_cur_prn+xx->b_len-3)
              {
                xx->b_cur_prn++;
                xx->b_cur_char++;
                print_in_box(xx);
              }
            else
              new_cursor_box(xx,xx->b_cur_char+1);
      break;
    case mov_supp:
      if (xx->b_cur_char>len_b_pstr)
          write_char(BELL);
        else
          {
         /* b_pstr^:=copy(b_pstr^,1,b_cur_char-1)+
                     copy(b_pstr^,b_cur_char+1,length(b_pstr^)-b_cur_char); */
            mem_move((pointer) (xx->b_pstr+xx->b_cur_char+1),
                     (pointer) (xx->b_pstr+xx->b_cur_char),
                     len_b_pstr - xx->b_cur_char);
            ((byte) *(xx->b_pstr))--;
            if (len_b_pstr>xx->b_len-2)
                if (len_b_pstr<xx->b_cur_prn+xx->b_len-3)
                    xx->b_cur_prn--;
            print_in_box(xx);
          }
      break;
    case mov_begin:
      xx->b_cur_prn=1;
      xx->b_cur_char=1;
      print_in_box(xx);
      break;
    case mov_end:
      if (len_b_pstr<255)
          xx->b_cur_char=len_b_pstr+1;
        else
          xx->b_cur_char=255;
      if (len_b_pstr>=xx->b_len-2)
          xx->b_cur_prn=xx->b_cur_char - xx->b_len+3;
      print_in_box(xx);
      break;
    default:
      if (mov_exit==no_mov)
          switch(sys_key) {
            case BCKSP:
              if (xx->b_cur_char==1)
                  write_char(BELL);
                else
                  {
                    if (xx->b_cur_char==xx->b_cur_prn)
                        xx->b_cur_prn--;
                    xx->b_cur_char--;
                 /* b_pstr^:=copy(b_pstr^,1,b_cur_char-1)+
                             copy(b_pstr^,b_cur_char+1,
                                  length(b_pstr^)-b_cur_char); */
                    mem_move((pointer) (xx->b_pstr+xx->b_cur_char+1),
                             (pointer) (xx->b_pstr+xx->b_cur_char),
                             len_b_pstr-xx->b_cur_char);
                    ((byte) *(xx->b_pstr))--;
                    print_in_box(xx);
                  }
              break;
            default:
              if (sys_key<' ' || sys_key>127)
                  write_char(BELL);
                else
                  {
                 /* b_pstr^:=copy(b_pstr^,1,b_cur_char-1)+sys_key+
                               copy(b_pstr^,b_cur_char,
                                    length(b_pstr^)-b_cur_char+1); */
                    mem_move((pointer) (xx->b_pstr+xx->b_cur_char),
                             (pointer) (xx->b_pstr+xx->b_cur_char+1),
                             len_b_pstr-xx->b_cur_char+1);
                    ((byte) *(xx->b_pstr))++;
                    (char) *(xx->b_pstr+xx->b_cur_char)=sys_key;
                    xx->b_cur_char++;
                    if (xx->b_cur_char>xx->b_cur_prn+xx->b_len-3)
                        xx->b_cur_prn++;
                    print_in_box(xx);
                  }
          }
  }
}

void pascal select_drop_box(p_input_box wbox)
{
  save_box(wbox->b_col,wbox->b_lin,wbox->b_col+wbox->b_len-1,
           wbox->b_lin+wbox->u_box.u_sel.b_hei-1);
  wbox->u_box.u_sel.b_stat=true;
  wbox->u_box.u_sel.b_draw=true;
  wbox->u_box.u_sel.b_draw_frame=true;
  draw_input_box(wbox);
}

void pascal key_select_box(void)
{
  switch(mov_exit) {
    case mov_cr:
      if (xxx.b_is_drop && !(xxx.b_stat))
          select_drop_box(xx);
        else
          {
            if (xxx.b_is_drop)
                {
                  deselect_drop_box(xx);
                  draw_input_box(xx);
                }
            if (!(xxx.b_select) ||
                xxx.b_exit_sel(xxx.b_prn_context,xxx.b_itab+xxx.b_iofs-1))
                goto_next_box(xx);
          }
      break;
    case mov_left:
    case mov_stab:
      goto_prev_box(xx);
      break;
    case mov_right:
    case mov_tab:
      goto_next_box(xx);
      break;
    case mov_up:
      if (!(xxx.b_is_drop) || xxx.b_stat)
          if (xxx.b_iofs>1)
              {
                print_in_box(xx);
                xxx.b_iofs--;
                mouse_cursor(xx);
                x_print_in_box(xx,true);
              }
            else
              if (xxx.b_itab>1)
                  {
                    xxx.b_itab--;
                    xxx.b_draw=true;
                    xxx.b_draw_frame=false;
                    draw_input_box(xx);
                  }
                else
                  write_char(BELL);
      break;
    case mov_down:
      if (xxx.b_is_drop && !(xxx.b_stat))
          select_drop_box(xx);
        else
          if ((xxx.b_itab+xxx.b_iofs-1<xxx.b_imax) &&
              (xxx.b_iofs<xxx.b_hei-2))
              {
                print_in_box(xx);
                xxx.b_iofs++;
                mouse_cursor(xx);
                x_print_in_box(xx,true);
              }
            else
              if (xxx.b_itab+xxx.b_hei-2<=xxx.b_imax)
                  {
                    xxx.b_itab++;
                    xxx.b_draw=true;
                    xxx.b_draw_frame=false;
                    draw_input_box(xx);
                  }
                else
                  write_char(BELL);
      break;
    case mov_page_up:
      if (!(xxx.b_is_drop) || xxx.b_stat)
          if (xxx.b_itab<=1)
              write_char(BELL);
            else
              {
                if (xxx.b_itab<=xxx.b_hei-2)
                    xxx.b_itab=1;
                  else
                    xxx.b_itab-=xxx.b_hei-2;
                xxx.b_draw=true;
                xxx.b_draw_frame=false;
                draw_input_box(xx);
              }
      break;
    case mov_page_down:
      if (!(xxx.b_is_drop) || xxx.b_stat)
          if (xxx.b_itab+xxx.b_hei-2>xxx.b_imax)
              write_char(BELL);
            else
              {
                xxx.b_itab+=xxx.b_hei-2;
                if (xxx.b_itab+xxx.b_hei-3>xxx.b_imax)
                    xxx.b_itab=xxx.b_imax-xxx.b_hei+3;
                xxx.b_draw=true;
                xxx.b_draw_frame=false;
                draw_input_box(xx);
              }
      break;
  }
}

void pascal far box_key(pdata,nmsg)
pointer pdata;
word nmsg;
{
  switch(xx->b_typ) {
    case check_box:key_check_box();break;
    case input_box:key_input_box();break;
    case select_box:key_select_box();break;
  }
}

void pascal far box_mouse(pdata,nmsg)
pointer pdata;
word nmsg;
{
  p_input_box wbox,wsbox;
  byte lm,cm,h,h1,h2;
  boolean f,f_sel;
  word wmsg;

  cm=sys_mouse_col();
  lm=sys_mouse_lin();
  wsbox=xx;
  f=false;
  f_sel=false;
  wbox=last_box_man->first_box;
  while (!f && (pointer) wbox!=NIL)
  {
    h1=0;
    h2=0;
    if (wbox->b_typ==select_box)
        if (!(wbox->u_box.u_sel.b_is_drop) || wbox->u_box.u_sel.b_stat)
            h=wbox->u_box.u_sel.b_hei-1;
          else
            {
              h=0;
              h1=2;
              h2=1;
            }
      else
        h=2;
    if (wbox->b_col-h2<=cm &&
        cm<wbox->b_col+wbox->b_len-h2 &&
        wbox->b_lin-h1<=lm &&
        lm<=wbox->b_lin+h)
        {
          xx=wbox;
          f=true;
        }
    if (!f)
        wbox=wbox->next_box;
  }
  if (f && wsbox!=xx)
      {
        draw_input_box(wsbox);
        draw_input_box(xx);
      }
  if (f)
      switch(xx->b_typ) {
        case check_box:
          wmsg=xx->u_box.b_nmsg;
          post_quit_box_message(wmsg);
          break;
        case input_box:
          if (xxy.b_left_arrow && (cm==xx->b_col) && (lm==xx->b_lin+1))
              {
                xx->b_cur_prn--;
                xx->b_cur_char--;
                draw_input_box(xx);
              }
          if (xxy.b_right_arrow && (cm==xx->b_col+xx->b_len-1) &&
              (lm==xx->b_lin+1))
              {
                xx->b_cur_prn++;
                xx->b_cur_char++;
                draw_input_box(xx);
              }
          break;
        case select_box:
          if (xxx.b_is_drop && !(xxx.b_stat))
              select_drop_box(xx);
            else
              {
                if (xxx.b_up_arrow && (cm==xx->b_col+xx->b_len-1) &&
                    (lm==xx->b_lin+1))
                    {
                      xxx.b_itab--;
                      xxx.b_draw=true;
                      xxx.b_draw_frame=false;
                      draw_input_box(xx);
                      delay(300);
                      while(get_new_pressed()!=no_button)
                        if (xxx.b_itab>1)
                            {
                              xxx.b_itab--;
                              xxx.b_draw=true;
                              xxx.b_draw_frame=false;
                              draw_input_box(xx);
                            }
                          else
                            write_char(BELL);
                    }
                if (xxx.b_down_arrow &&
                    (cm==xx->b_col+xx->b_len-1) && (lm==xx->b_lin+xxx.b_hei-2))
                    {
                      xxx.b_itab++;
                      xxx.b_draw=true;
                      xxx.b_draw_frame=false;
                      draw_input_box(xx);
                      delay(300);
                      while(get_new_pressed()!=no_button)
                        if (xxx.b_itab+xxx.b_hei-3<xxx.b_imax)
                            {
                              xxx.b_itab++;
                              xxx.b_draw=true;
                              xxx.b_draw_frame=false;
                              draw_input_box(xx);
                            }
                          else
                            write_char(BELL);
                    }
                if (cm>xx->b_col && cm<xx->b_col+xx->b_len-1 &&
                    lm>xx->b_lin && lm<xx->b_lin+xxx.b_hei-1 &&
                    xxx.b_itab+lm-xx->b_lin-1<=xxx.b_imax)
                    {
                      print_in_box(xx);
                      xxx.b_iofs=lm-xx->b_lin;
                      mouse_cursor(xx);
                      x_print_in_box(xx,true);
                      if (xxx.b_exit_sel(xxx.b_prn_context,
                                         xxx.b_itab+xxx.b_iofs-1))
                          f_sel=(nmsg==MS_L2MOUS);
                        else
                          f_sel=false;
                    }
              }
          break;
      }
  if (f_sel)
      {
        goto_next_box(xx);
        delay(100);
      }
}
