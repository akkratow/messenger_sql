Drop schema if EXISTS messenger CASCADE;
CREATE SCHEMA messenger AUTHORIZATION postgres;

CREATE SEQUENCE messenger.dict_groups_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 9223372036854775807
	START 1
	CACHE 1
	NO CYCLE;
-- DROP SEQUENCE messenger.dict_messages_id_seq;

CREATE SEQUENCE messenger.dict_messages_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 9223372036854775807
	START 1
	CACHE 1
	NO CYCLE;

CREATE SEQUENCE messenger.dict_users_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 9223372036854775807
	START 1
	CACHE 1
	NO CYCLE;
-- DROP SEQUENCE messenger.logs_id_seq;

CREATE SEQUENCE messenger.logs_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 9223372036854775807
	START 1
	CACHE 1
	NO CYCLE;
-- DROP SEQUENCE messenger.map_usegru_id_seq;

CREATE SEQUENCE messenger.map_usegru_id_seq
	INCREMENT BY 1
	MINVALUE 1
	MAXVALUE 9223372036854775807
	START 1
	CACHE 1
	NO CYCLE;
-- Справочник групп
CREATE TABLE messenger.dict_groups (
	id bigserial NOT NULL,
	group_name text NULL, -- Имя группы
	creat_at timestamp NOT NULL,-- Дата создания группы
	CONSTRAINT dict_groups_pkey PRIMARY KEY (id)
);

-- Справочник Пользователей
CREATE TABLE messenger.dict_users (
	id bigserial NOT NULL, 
	username text NULL, -- Имя пользователя
	created_at timestamp NOT NULL, -- Дата создания страницы
	CONSTRAINT dict_user_pkey PRIMARY KEY (id),
	CONSTRAINT dict_username UNIQUE (username)
);
-- Справочник сообщений
CREATE TABLE messenger.dict_messages (
	id bigserial NOT NULL,
	created_at timestamp NOT NULL, -- дата отпраки сообщения
	message_content text NOT NULL, -- содержимое сообщения
	sender_id int8 NOT NULL, -- отправитель
	axeptor_id int8 NOT NULL, -- получатель
	message_type bpchar(1) DEFAULT 's'::bpchar NULL,  -- тип сообщения
	CONSTRAINT dict_messages_pkey PRIMARY KEY (id),
	CONSTRAINT dict_messages_senderid FOREIGN KEY (sender_id) REFERENCES messenger.dict_users(id)
);
-- Справочник Логов
CREATE TABLE messenger.logs (
	id bigserial NOT NULL,
	send_id int8 NOT NULL, -- отправитель
	axept_id int8 NOT NULL, -- получатель
	log_type text NOT NULL, -- содержимое сообщения
	created_dtmm timestamp NOT NULL, -- дата отпраки сообщения
	CONSTRAINT logs_pkey PRIMARY KEY (id),
	CONSTRAINT dict_messages FOREIGN KEY (send_id) REFERENCES messenger.dict_users(id)
);
-- Маппер пользователей и групп
CREATE TABLE messenger.map_usegru (
	id bigserial NOT NULL,
	user_id int8 NOT NULL, -- идентификатор пользователя
	group_id int8 NOT NULL, -- идентификатор группы
	CONSTRAINT map_usegru_pkey PRIMARY KEY (id),
	CONSTRAINT map_usegru_uq UNIQUE (user_id, group_id),
	CONSTRAINT map_usegru_gruid FOREIGN KEY (group_id) REFERENCES messenger.dict_groups(id),
	CONSTRAINT map_usegru_useid FOREIGN KEY (user_id) REFERENCES messenger.dict_users(id)
);

CREATE OR REPLACE FUNCTION messenger.messegg(p_date timestamp without time zone, p_sender bigint, p_message text, p_axeptor bigint, p_type character)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
declare 
begin
	if p_message ilike any (array['%CENZORED%','%CENZORED%','%CENZORED%', '%CENZORED%', '%CENZORED%','%CENZORED%', '%CENZORED%']) -- проверка на запрещёные слова
	then	
		begin 
			raise notice 'отклонено';
			insert into messenger.logs (send_id,axept_id,log_type, created_dtmm)
			values (p_sender,p_axeptor,'Пшли  нах',p_date);
			return -1;
		end;
	else 
		begin
			raise notice 'Отправлено';
			insert into messenger.logs (send_id,axept_id,log_type, created_dtmm)
			values (p_sender,p_axeptor,'Отправлено',p_date);
			if p_type = 's'
				then
					begin
						if (select count(*) from messenger.dict_users where id=p_axeptor and created_at<=p_date)<1
						then 
							begin
								raise notice 'Пользователь не найден';
								insert into messenger.logs (send_id,axept_id,log_type, created_dtmm)
								values (p_sender,p_axeptor,'Пользователь не найден',p_date);
								return -1;
							end;
						end if;
						insert into messenger.dict_messages (created_at, sender_id,message_content , axeptor_id ,message_type)
						select p_date, p_sender ,p_message , p_axeptor, p_type; 
						raise notice 'Личное сообщение';
						insert into messenger.logs (send_id,axept_id,log_type, created_dtmm)
						values (p_sender,p_axeptor,'Личное сообщение',p_date);
						return 1;
					end;
				else
					begin
						if (select count(*) from messenger.dict_groups where id=p_axeptor and creat_at<=p_date)<1
						then 
							begin
								raise notice 'Группа не найдена';
								insert into messenger.logs (send_id,axept_id,log_type, created_dtmm)
								values (p_sender,p_axeptor,'Группа не найдена',p_date);
								return -1;
							end;
						end if;
						insert into messenger.dict_messages (created_at, sender_id,message_content , axeptor_id ,message_type)
						select p_date, p_sender ,p_message , p_axeptor, 'g'; 
						raise notice 'Групповое сообщение';
						insert into messenger.logs (send_id,axept_id,og_type, created_dtmm)
						values (p_sender,p_axeptor,'Групповое сообщение',p_date);
						return 2;
					end;
			end if;
		end;
	end if;
end;
$function$
;