#include "dbrun.h"

/* Unit DBRUN (Implementation) */
extern pointer pascal xget_mem(word);
extern void pascal xfree_mem(pointer,word);
extern byte pascal xport(word);
extern void pascal set_ctl_fnc(char k);
extern char get_sys_key(void);

extern char far *sh,*kp,*mb,*av,*ap,*rs;

#define new(x) (pointer) (x)=xget_mem((word) sizeof(*(x)))
#define dispose(x) xfree_mem((pointer) (x),(word) sizeof(*(x)))

byte pascal far sys_mouse_col(void)
{
  byte x;

  x=click_mouse.col;
  click_mouse.col=0;
  return x;
}

byte pascal far sys_mouse_lin(void)
{
  byte x;

  x=click_mouse.lin;
  click_mouse.lin=0;
  return x;
}

void pascal far reverse_attr()
{
  byte i,j;

  i=textattr & 0x70;
  j=textattr & 0x07;
  textattr=(textattr ^ j) | (i >> 4);
  textattr=(textattr ^ i) | (j << 4);
}

void pascal far push_msg(nmsg,mproc,mdata)
word nmsg;
void pascal far (*mproc)(pointer,word);
pointer mdata;
{
  p_list_msg wlmsg;
  p_stack_proc wsprc;

  wlmsg=last_msg_man->first_msg;
  while (((pointer) wlmsg!=NIL) && (wlmsg->nmsg!=nmsg))
    wlmsg=wlmsg->next_msg;
  if ((pointer) wlmsg==NIL)
      {
        new(wlmsg);
        wlmsg->next_msg=last_msg_man->first_msg;
        wlmsg->nmsg=nmsg;
        wlmsg->last_proc=(p_stack_proc) NIL;
        last_msg_man->first_msg=wlmsg;
      }
  new(wsprc);
  wsprc->prev_proc=wlmsg->last_proc;
  wsprc->fproc=mproc;
  wsprc->fdata=mdata;
  wlmsg->last_proc=wsprc;
}

void pascal far pop_msg(word nmsg)
{
  p_list_msg wlmsg,wpmsg;
  p_stack_proc wsprc;

  wpmsg=(p_list_msg) NIL;
  wlmsg=last_msg_man->first_msg;
  while ((wlmsg!=(p_list_msg) NIL) && (wlmsg->nmsg!=nmsg))
  {
    wpmsg=wlmsg;
    wlmsg=wlmsg->next_msg;
  }
  if (wlmsg!=(p_list_msg) NIL)
      {
        if (wlmsg->last_proc!=(p_stack_proc) NIL)
            {
              wsprc=wlmsg->last_proc;
              wlmsg->last_proc=wlmsg->last_proc->prev_proc;
              dispose(wsprc);
            }
        if (wlmsg->last_proc==(p_stack_proc) NIL)
            {
              if (wpmsg==(p_list_msg) NIL)
                  last_msg_man->first_msg=wlmsg->next_msg;
                else
                  wpmsg->next_msg=wlmsg->next_msg;
              dispose(wlmsg);
            }
      }
}

void pascal far wait_message(word nmsg)
{
  p_list_send wlwait;

  new(wlwait);
  wlwait->next_send=last_msg_man->first_wait;
  last_msg_man->first_wait=wlwait;
  last_msg_man->first_wait->nmsg=nmsg;
}

void pascal far del_wait(word nmsg)
{
  p_list_send wlwait,wpwait;

  wpwait=(p_list_send) NIL;
  wlwait=last_msg_man->first_wait;
  while ((wlwait!=(p_list_send) NIL) && (wlwait->nmsg!=nmsg))
  {
    wpwait=wlwait;
    wlwait=wlwait->next_send;
  }
  if (wlwait!=(p_list_send) NIL)
      {
        if (wpwait==(p_list_send) NIL)
            last_msg_man->first_wait=last_msg_man->first_wait->next_send;
          else
            wpwait->next_send=wlwait->next_send;
        dispose(wlwait);
      }
}

boolean waited_msg(word nmsg)
{
  p_list_send wlwait;

  if (last_msg_man->first_wait==(p_list_send) NIL)
      return true;
    else
      {
        wlwait=last_msg_man->first_wait;
        while (wlwait!=(p_list_send) NIL)
          if (wlwait->nmsg==nmsg)
              return true;
            else
              wlwait=wlwait->next_send;
      }
  return false;
}

void run_msg(word nmsg)
{
  p_list_msg wlmsg;
  p_stack_proc wsprc;

  if (waited_msg(nmsg))
      {
        wlmsg=last_msg_man->first_msg;
        while ((wlmsg!=(p_list_msg) NIL) && (wlmsg->nmsg!=nmsg))
          wlmsg=wlmsg->next_msg;
        if (wlmsg!=(p_list_msg) NIL)
            if (wlmsg->last_proc!=(p_stack_proc) NIL)
                (wlmsg->last_proc->fproc)(wlmsg->last_proc->fdata,nmsg);
      }
}

void pascal far send_message(word nmsg)
{
  run_msg(nmsg);
}

void pascal far post_message(word nmsg)
{
  p_list_send wlsend;

  if (nmsg>0)
      {
        new(wlsend);
        wlsend->nmsg=nmsg;
        wlsend->next_send=(p_list_send) NIL;
        if (last_msg_man->list_man.first_send==(p_list_send) NIL)
            last_msg_man->list_man.first_send=wlsend;
          else
            last_msg_man->list_man.last_send->next_send=wlsend;
        last_msg_man->list_man.last_send=wlsend;
      }
}

word read_message(void)
{
  p_list_send wlsend;
  word x;

  wlsend=last_msg_man->list_man.first_send;
  x=wlsend->nmsg;
  last_msg_man->list_man.first_send=wlsend->next_send;
  dispose(wlsend);
  return x;
}

void done_main(void)
{
  p_env_msg_man wenv;
  p_list_send wsend;

  wenv=last_msg_man;
  while (wenv->list_man.first_send!=(p_list_send) NIL)
  {
      wsend=wenv->list_man.first_send->next_send;
      dispose(wenv->list_man.first_send);
      wenv->list_man.first_send=wsend;
  }
  last_msg_man=wenv->prev_env;
  dispose(wenv);
}

void pascal far run_main()
{
  byte b_ms;

  while ((last_msg_man->first_msg!=(p_list_msg) NIL) ||
         (last_msg_man->first_wait!=(p_list_send) NIL))
  {
    if (is_mouse_enabled())
        show_mouse();
    if (keypressed())
        {
          sys_key=get_sys_key();
          if (ctl_fnc==ESC)
              run_msg(MS_ESC);
            else
              if (ctl_fnc>PF)
                  run_msg(MS_FNC);
                else
                  if (mov_exit!=mov_cr && mov_exit!=no_mov)
                      run_msg(MS_MOV);
                    else
                      run_msg(MS_KEY);
        }
      else
        {
          b_ms=get_double_click();
          if (b_ms!=no_button)
              {
                click_mouse.col=get_new_mouse_column();
                click_mouse.lin=get_new_mouse_line();
                if (b_ms==right_button)
                    if (mouse_man.double_click)
                        run_msg(MS_R2MOUS);
                      else
                        run_msg(MS_R1MOUS);
                  else
                    if (mouse_man.double_click)
                        run_msg(MS_L2MOUS);
                      else
                        run_msg(MS_L1MOUS);
              }
            else
              if (last_msg_man->list_man.first_send!=(p_list_send) NIL)
                  run_msg(read_message());
        }
  }
  done_main();
  if (is_mouse_enabled())
      hide_mouse();
}

void pascal far init_main()
{
  p_env_msg_man wenv;

  new(wenv);
  wenv->prev_env=last_msg_man;
  wenv->first_msg=(p_list_msg) NIL;
  wenv->first_wait=(p_list_send) NIL;
  wenv->list_man.first_send=(p_list_send) NIL;
  wenv->list_man.last_send=(p_list_send) NIL;
  last_msg_man=wenv;
}

